# Mobile development on macOS

Run from the repository root. All output stays in ignored `builds/`. The scripts never upload, request provisioning, or sign a release.

| Command | Result |
|---|---|
| `tools/mobile.py android-debug` | Locally debug-signed ARM64 APK in `builds/android/PaperFootball-debug.apk` |
| `tools/mobile.py ios-debug` | Fresh Xcode project under `builds/ios/debug-*/` |
| `tools/mobile.py android-bundle` | Unsigned release AAB with full native debug symbols in `builds/android/PaperFootball-unsigned.aab` |
| `tools/mobile.py ios-release` | Xcode project with the release Godot engine under `builds/ios/release-*/` |
| `tools/check-mobile.sh` | Regression suite, three headless pack launches, all four exports and unsigned ARM64 Debug and Release device builds |

Each export prints its output path last. Add `--smoke` to launch just that preset's game pack for 300 frames. Android outputs replace earlier files after verification. Each Xcode export uses a fresh directory so previous signing selections survive in the older project. Remove old generated directories when you no longer need them.

## Toolchain

- Use Python 3.9+, Godot **4.7.2 stable** and matching standard export templates. Set `GODOT_BIN` to the editor executable if needed. The regression runner also expects `godot` and `timeout` on PATH.
- In Godot Editor Settings → Export → Android, point Java SDK Path at the home printed by `/usr/libexec/java_home -v 17` and Android SDK Path at `~/Library/Android/sdk` or your SDK. Check the local debug keystore. This setup used platform 36, build-tools 36.0.0 and platform-tools. The script falls back to the default SDK if the shell path lacks adb. Gradle may need network access to populate an empty cache. See [Godot Android export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html).
- Use full Xcode with the iOS SDK and completed first launch. The scripts default to `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` even when xcode-select points to Command Line Tools. They leave system settings alone.
- The exporter stages `project.godot`, presets, assets, resources, scenes and scripts. Add new runtime directories to `prepare()` in `tools/mobile.py`. Tests and screenshots stay out of the app.

## Identity and layout

The proposed Android package and Apple bundle ID are both `com.corebreach.paperfootball`. Confirm ownership before distribution. Change both Android package entries and the iOS bundle identifier together in `export_presets.cfg`. Both platforms use `config/version` in `project.godot` for the public version (initially `0.1.0`). Increase both Android `version/code` entries and iOS `application/version` together for each new distributed build (initially `1`).

Portrait uses GL Compatibility with ETC2/ASTC imports. The match fits a 432 × 888 layout inside the safe rectangle. The HUD uses any extra height to put the scores and controls near the edges. Check both sets of score slips, scoring edge, restart button, confirmation card and swipe alignment on small and tall phones and a tablet. Background and resume mid-swipe, then verify a fresh touch is required.

## Android device

Enable USB debugging, connect and authorize the test phone, then replace SERIAL with its entry from the device list. The APK targets ARM64, Android 7.0 (API 24) or later.

```sh
tools/mobile.py android-debug
ADB="$HOME/Library/Android/sdk/platform-tools/adb"
"$ADB" devices
"$ADB" -s SERIAL install -r builds/android/PaperFootball-debug.apk
"$ADB" -s SERIAL shell am start -W -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -p com.corebreach.paperfootball
```

Use the correct SDK path if customized. Debug and release share an ID. Android rejects updates from a different key. Use a separate test device or back up data before removing an existing package. See [Android Debug Bridge](https://developer.android.com/tools/adb).

## iPhone and iPad

1. Run `tools/mobile.py ios-debug`. Open the printed `PaperFootball.xcodeproj` in Xcode. Godot requires a team even for project-only export. The script supplies a dummy value in the temporary copy and removes it from the generated Xcode settings and export plist. No team is preselected.
2. Add your Apple account in Xcode, select the PaperFootball target, enable automatic signing under Signing & Capabilities and choose your development team. Use a team-owned bundle ID. Keep all signing material outside this repository.
3. Pair and trust a physical device, enable Developer Mode if prompted, choose it as the destination and run with ⌘R. The deployment target is iOS 15. Re-export after game changes.

The inspected 4.7.2 simulator archive contains x86_64 code only. The installed iOS 27.2 simulator runtimes require ARM64. Use a device here or a matching template with an ARM64 **simulator** slice. Device ARM64 builds use a separate library. See [Godot iOS export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html) and [Apple device testing](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices).

## Android release

Build from the release checkout with the project exporter. A direct Godot editor export skips the native symbol step.

```sh
GODOT_BIN="$HOME/.local/bin/godot-test" tools/mobile.py android-bundle --smoke
```

The first build uses `curl` to download the official [Godot Android release symbols](https://github.com/godotengine/godot/releases/expanded_assets/4.7.2-stable) (about 744 MiB). The exporter checks the SHA-256 digest on every use. For offline builds, place the original ZIP in `builds/android/symbols/` and populate the Gradle cache in advance. Install Android NDK `29.0.14206865` in the SDK or set `ANDROID_NDK_HOME` to an NDK with `llvm-objcopy` and `llvm-readelf`.

The exporter embeds full debug files under `BUNDLE-METADATA/com.android.tools.build.debugsymbols/` before signing. It checks the ELF build ID and debug sections for every native library and runs bundletool validation before replacing the output. If the build fails, stop. Any previous AAB at the output path belongs to an earlier build.

When upgrading Godot, update `VERSION` and `SHA256` in `tools/play_symbols.py` using the official `template_release.android.zip` symbol asset for the matching templates. New native dependencies need their own matching symbols.

For an authorized release, use the existing upload key stored outside the checkout. Set `UPLOAD_KEYSTORE` to its path and `UPLOAD_ALIAS` to its alias. Let jarsigner prompt for passwords. Keep the signed output private.

```sh
export JAVA_HOME="$(/usr/libexec/java_home -v 17)"
"$JAVA_HOME/bin/jarsigner" -keystore "$UPLOAD_KEYSTORE" \
  -signedjar builds/android/PaperFootball-signed.aab \
  builds/android/PaperFootball-unsigned.aab "$UPLOAD_ALIAS"
"$JAVA_HOME/bin/jarsigner" -verify -verbose -certs builds/android/PaperFootball-signed.aab
python3 tools/play_symbols.py builds/android/PaperFootball-signed.aab
```

Verify the expected signer and test generated APKs before distribution. Never use the debug key for a release. See [Android app signing](https://developer.android.com/studio/publish/app-signing).

Upload the verified signed AAB in the usual Play Console release flow. [Google Play imports the native symbols automatically](https://developer.android.com/build/include-native-symbols). The [bundle metadata stays out of installed APKs](https://developer.android.com/guide/app-bundle/app-bundle-format). After processing, open the uploaded version code in App bundle explorer and confirm **Downloads → Assets → Native debug symbols**. No separate ZIP upload or Play API credentials are needed.

## TestFlight preparation

Confirm Apple Developer Program access, the registered identifier, matching App Store Connect record, version and unused build number. Review the app icon, privacy manifest, data disclosures and export compliance. Run `tools/mobile.py ios-release`, open the **release** project, select the distribution team, choose a generic iOS device and use Product → Archive. Inspect and validate the signed archive in Organizer. Stop before uploading.

After a separately authorized upload, wait for processing, complete beta information and assign the build to internal testers. External testing may require beta review. See [Apple’s TestFlight overview](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/).
