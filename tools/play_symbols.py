"""Package full Godot symbols in unsigned AABs and verify them before Play upload."""
import argparse
import hashlib
import os
from pathlib import Path
import re
import subprocess
import tempfile
from zipfile import ZIP_DEFLATED, ZipFile

# Published template_release.android.zip digest from the official GitHub release.
VERSION = "4.7.2"
SHA256 = "4bc879f6ef3967dadd55d60382fe36cd79c700877280e5b410527a5ddcb72e49"
ARCHIVE = f"Godot_native_debug_symbols.{VERSION}.stable.template_release.android.zip"
URL = f"https://github.com/godotengine/godot/releases/download/{VERSION}-stable/{ARCHIVE}"
METADATA = "BUNDLE-METADATA/com.android.tools.build.debugsymbols/"


def check_digest(path):
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    if digest.hexdigest() != SHA256:
        raise SystemExit(f"Godot symbol archive checksum mismatch: {path}. Expected {SHA256}.")


def symbol_archive(version, cache):
    if not version.startswith(f"{VERSION}.stable.official."):
        raise SystemExit(f"No pinned symbols for {version}. Update VERSION and SHA256 in play_symbols.py.")
    path = cache / ARCHIVE
    if path.exists():
        check_digest(path)
        return path
    cache.mkdir(parents=True, exist_ok=True)
    print(f"Downloading {URL}", flush=True)
    with tempfile.TemporaryDirectory(dir=cache) as temp:
        download = Path(temp) / ARCHIVE
        subprocess.run(["curl", "--fail", "--location", "--proto", "=https", "--silent",
                        "--show-error", "--retry", "2", "--output", download, URL],
                       timeout=900, check=True)
        check_digest(download)
        download.replace(path)
    return path


def ndk_tools():
    sdk = os.getenv("ANDROID_HOME") or os.getenv("ANDROID_SDK_ROOT") or Path.home() / "Library/Android/sdk"
    ndk = Path(os.environ.get("ANDROID_NDK_HOME", Path(sdk) / "ndk/29.0.14206865"))
    for folder in ndk.glob("toolchains/llvm/prebuilt/*/bin"):
        if all((folder / exe).is_file() for exe in ("llvm-readelf", "llvm-objcopy")):
            return folder
    raise SystemExit(f"Missing Android NDK LLVM tools under {ndk}. Set ANDROID_NDK_HOME.")


def libraries(bundle):
    # One metadata entry per ABI and library, even if more modules are added.
    result = {}
    for entry in bundle.namelist():
        match = re.fullmatch(r"[^/]+/lib/([^/]+/[^/]+\.so)", entry)
        if match:
            name = match[1]
            if name in result:
                raise SystemExit(f"Ambiguous native library: {name}")
            result[name] = entry
    if not result:
        raise SystemExit("No native libraries found in the release AAB.")
    return result


def build_id(tools, path, debug=False):
    result = subprocess.run([tools / "llvm-readelf", "-n", "-S", path],
                            capture_output=True, text=True, timeout=60)
    if result.returncode:
        raise SystemExit(f"Cannot inspect {path.name}: {result.stderr}")
    for warning in result.stderr.splitlines():
        # --only-keep-debug intentionally omits the runtime dynamic table.
        if not (debug and warning.endswith("no valid dynamic table was found")):
            print(warning)
    info = result.stdout
    match = re.search(r"Build ID: ([0-9a-f]+)", info)
    if not match:
        raise SystemExit(f"Missing ELF build ID: {path.name}")
    if debug and not all(section in info for section in (".debug_info ", ".debug_line ", ".symtab ")):
        raise SystemExit(f"Missing full debug information: {path.name}")
    return match[1]


def verify(path):
    tools = ndk_tools()
    with ZipFile(path) as bundle, tempfile.TemporaryDirectory() as tmp:
        libs = libraries(bundle)
        expected = {METADATA + name + ".dbg" for name in libs}
        found = [n for n in bundle.namelist() if n.startswith(METADATA)]
        if sorted(found) != sorted(expected):
            raise SystemExit(f"Missing, duplicate or unexpected native symbols. Expected {sorted(expected)}, got {found}")
        for name, entry in libs.items():
            runtime = bundle.extract(entry, tmp)
            symbols = bundle.extract(METADATA + name + ".dbg", tmp)
            actual = build_id(tools, Path(runtime))
            if actual != build_id(tools, Path(symbols), debug=True):
                raise SystemExit(f"Native symbol build ID mismatch: {name}")
            print(f"Verified native symbols: {name} ({actual})")


def embed(path, archive):
    # The staged AAB is unsigned and disposable. Keep all runtime files intact.
    tools = ndk_tools()
    with ZipFile(archive) as source, ZipFile(path, "a", ZIP_DEFLATED, compresslevel=4) as bundle:
        if any(n.startswith(METADATA) for n in bundle.namelist()):
            raise SystemExit("This AAB already has native symbol metadata.")
        for name in libraries(bundle):
            if name not in source.namelist():
                raise SystemExit(f"No matching Godot symbols for {name}.")
            with tempfile.TemporaryDirectory(dir=path.parent) as tmp:
                library = Path(source.extract(name, tmp))
                # Same ELF extraction and metadata layout as Android Gradle Plugin FULL.
                debug = library.with_suffix(".so.dbg")
                subprocess.run([tools / "llvm-objcopy", "--only-keep-debug", library, debug],
                               check=True, timeout=120)
                bundle.write(debug, METADATA + name + ".dbg")
    verify(path)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Verify native symbols in the final Android App Bundle.")
    parser.add_argument("bundle", type=Path)
    verify(parser.parse_args().bundle)
