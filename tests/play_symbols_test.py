"""Check the final AAB and exercise release failures with disposable archives."""
import tempfile
import unittest
from pathlib import Path
from zipfile import ZipFile

import play_symbols


class PlaySymbolsTest(unittest.TestCase):
    bundle = Path("builds/android/PaperFootball-unsigned.aab")

    def test_exported_bundle(self):
        play_symbols.verify(self.bundle)

    def test_bad_cache(self):
        with tempfile.TemporaryDirectory() as temp:
            cache = Path(temp)
            (cache / play_symbols.ARCHIVE).write_bytes(b"incomplete")
            with self.assertRaisesRegex(SystemExit, "checksum mismatch"):
                play_symbols.symbol_archive(f"{play_symbols.VERSION}.stable.official.test", cache)

    def test_reject_invalid_symbols(self):
        # Use real ELF files to exercise readelf and the build ID comparison.
        prefix = "arm64-v8a/"
        engine = prefix + "libgodot_android.so"
        runtime = prefix + "libc++_shared.so"
        with ZipFile(self.bundle) as source, tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "invalid.aab"
            for name, debug, error in (
                (runtime, None, "Missing, duplicate or unexpected"),
                (runtime, "base/lib/" + runtime, "Missing full debug information"),
                (engine, play_symbols.METADATA + runtime + ".dbg", "build ID mismatch"),
            ):
                with self.subTest(error=error):
                    with ZipFile(path, "w") as bad:
                        bad.writestr("base/lib/" + name, source.read("base/lib/" + name))
                        if debug:
                            bad.writestr(play_symbols.METADATA + name + ".dbg", source.read(debug))
                    with self.assertRaisesRegex(SystemExit, error):
                        play_symbols.verify(path)


if __name__ == "__main__":
    unittest.main()
