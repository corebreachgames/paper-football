#!/usr/bin/env python3
"""Export from an isolated copy. No production signing or store operations."""
import argparse
import configparser
import os
import plistlib
import shutil
import subprocess
import tempfile
from pathlib import Path
from zipfile import ZipFile

import play_symbols

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "builds"
GODOT = os.getenv("GODOT_BIN") or shutil.which("godot") or "/Applications/Godot.app/Contents/MacOS/Godot"
TARGETS = {
    "android-debug": ("Android", "PaperFootball-debug.apk"),
    "android-bundle": ("Android Bundle", "PaperFootball-unsigned.aab"),
    "ios-debug": ("iOS", "PaperFootball.xcodeproj"),
    "ios-release": ("iOS", "PaperFootball.xcodeproj"),
}


def run(*command, cwd=None, timeout=300):
    result = subprocess.run(command, cwd=cwd, timeout=timeout, text=True,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    if result.returncode or "ERROR:" in result.stdout or "handle_crash" in result.stdout:
        raise SystemExit(result.stdout + f"\n{command[0]} failed (exit {result.returncode})")
    for line in result.stdout.splitlines():
        if "WARNING:" in line:
            print(line)
    return result.stdout.strip()


def android_tools():
    sdk = Path(os.getenv("ANDROID_HOME") or os.getenv("ANDROID_SDK_ROOT") or "/")
    if not (sdk / "platform-tools/adb").exists():
        sdk = Path.home() / "Library/Android/sdk"
    if not (sdk / "platform-tools/adb").exists():
        raise SystemExit("Set ANDROID_HOME to an SDK with platform-tools.")
    os.environ["ANDROID_HOME"] = os.environ["ANDROID_SDK_ROOT"] = str(sdk)
    os.environ["JAVA_HOME"] = run("/usr/libexec/java_home", "-v", "17")
    os.environ["PATH"] = os.environ["JAVA_HOME"] + "/bin:" + str(sdk / "platform-tools") + ":" + os.environ["PATH"]
    candidates = [p for p in (sdk / "build-tools").glob("*") if (p / "apksigner").exists()]
    if not candidates:
        raise SystemExit("Missing Android SDK build-tools.")
    return max(candidates, key=lambda p: tuple(int(i) for i in p.name.split(".") if i.isdigit()))


def prepare(source, ios):
    source.mkdir()
    for directory in ("assets", "resources", "scenes", "scripts"):
        shutil.copytree(ROOT / directory, source / directory)
    shutil.copyfile(ROOT / "project.godot", source / "project.godot")
    presets = (ROOT / "export_presets.cfg").read_text()
    config = configparser.ConfigParser(interpolation=None)
    config.optionxform = str  # Preserve case in Godot preset names and options.
    config.read_string(presets)
    apk, apple, bundle = (config[f"preset.{i}.options"] for i in range(3))
    if not (apk["version/code"] == bundle["version/code"] == apple["application/version"].strip('"')):
        raise SystemExit("Keep the Android version codes and iOS build number in sync.")
    if not (apk["package/unique_name"] == bundle["package/unique_name"] == apple["application/bundle_identifier"]):
        raise SystemExit("The mobile application IDs disagree.")
    if apple["application/export_project_only"] != "true":
        raise SystemExit("Expected an iOS project-only preset.")
    # Only the staging copy is unsigned. Keep the editor preset and APK signing intact.
    bundle["package/signed"] = "false"
    if ios:
        # Godot 4.7 insists on a team even for project-only exports.
        apple["application/app_store_team_id"] = '"0000000000"'
    with (source / "export_presets.cfg").open("w") as output:
        config.write(output, space_around_delimiters=False)
    run(GODOT, "--headless", "--path", source, "--import", "--quit-after", "120", "--max-fps", "60")


def finish_ios(folder):
    project = folder / "PaperFootball.xcodeproj/project.pbxproj"
    lines = project.read_text().splitlines(keepends=True)
    project.write_text("".join(line for line in lines if line.strip() not in
                               ("DevelopmentTeam = 0000000000;", "DEVELOPMENT_TEAM = 0000000000;")))
    app = folder / "PaperFootball"
    run("plutil", "-remove", "teamID", app / "export_options.plist")
    # Stock template includes empty permission prompts. The game uses none.
    info = app / "PaperFootball-Info.plist"
    data = plistlib.loads(info.read_bytes())
    for key in ("NSCameraUsageDescription", "NSMicrophoneUsageDescription", "NSPhotoLibraryUsageDescription"):
        if data.get(key) == "":
            del data[key]
    info.write_bytes(plistlib.dumps(data))
    run("plutil", "-lint", info, project, folder / "PrivacyInfo.xcprivacy")
    if not (folder / "PaperFootball.pck").stat().st_size:
        raise SystemExit("Empty iOS pack")


def verify_android(artifact, tools):
    with ZipFile(artifact) as archive:
        names = archive.namelist()
        if archive.testzip() or not any(n.endswith("/assets/project.binary") or n == "assets/project.binary" for n in names):
            raise SystemExit("Invalid Android archive or missing game")
        if artifact.suffix == ".aab":
            if "base/manifest/AndroidManifest.xml" not in names or "BundleConfig.pb" not in names:
                raise SystemExit("Missing bundle manifest or config")
            if any(n.startswith("META-INF/") and n.endswith((".RSA", ".DSA", ".EC")) for n in names):
                raise SystemExit("Expected an unsigned AAB")
            return
    run(tools / "apksigner", "verify", "--verbose", artifact)
    run(tools / "zipalign", "-c", "-P", "16", "4", artifact)
    print(run(tools / "aapt", "dump", "badging", artifact).splitlines()[0])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("target", choices=TARGETS)
    parser.add_argument("--smoke", action="store_true", help="Launch this preset's exported pack headlessly")
    args = parser.parse_args()
    preset, name = TARGETS[args.target]
    ios = preset == "iOS"
    debug = args.target.endswith("-debug")
    version = run(GODOT, "--version")
    print(args.target, version, flush=True)
    if ios:
        os.environ.setdefault("DEVELOPER_DIR", "/Applications/Xcode.app/Contents/Developer")
        run("xcrun", "--sdk", "iphoneos", "--show-sdk-version")
    else:
        tools = android_tools()
    OUT.mkdir(exist_ok=True)
    (OUT / ".gdignore").touch()
    with tempfile.TemporaryDirectory(dir=OUT, prefix=".mobile-") as temp:
        source = Path(temp) / "game"
        folder = Path(temp) / "out"
        folder.mkdir()
        prepare(source, ios)
        command = [GODOT, "--headless", "--path", source]
        if args.smoke:
            pack = Path(temp) / "smoke.pck"
            run(*command, "--export-pack", preset, pack)
            run(GODOT, "--headless", "--main-pack", pack, "--quit-after", "300", cwd=temp)
            print("Pack startup passed")
        if args.target == "android-bundle":
            symbols = play_symbols.symbol_archive(version, OUT / "android/symbols")
            command.append("--install-android-build-template")
        run(*command, "--export-debug" if debug else "--export-release", preset, folder / name, timeout=900)
        if ios:
            finish_ios(folder)
            parent = OUT / "ios"
            parent.mkdir(exist_ok=True)
            # Keep previous Xcode projects and any local signing selections intact.
            destination = Path(tempfile.mkdtemp(dir=parent, prefix="debug-" if debug else "release-"))
            folder.replace(destination)
        else:
            verify_android(folder / name, tools)
            if args.target == "android-bundle":
                play_symbols.embed(folder / name, symbols)
                gradle = source / "android/build"
                run(gradle / "gradlew", "--offline", "-I", ROOT / "tools/validate-bundle.gradle",
                    f"-PlocalBundle={folder / name}", "validateLocalBundle", cwd=gradle)
                print("bundletool validation passed")
            destination = OUT / "android"
            destination.mkdir(exist_ok=True)
            (folder / name).replace(destination / name)
        print(destination / name)


if __name__ == "__main__":
    try:
        main()
    except (OSError, subprocess.TimeoutExpired) as error:
        raise SystemExit(str(error))
