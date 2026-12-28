#!/bin/bash
# Build both configurations without selecting a team or contacting any store.
set -euo pipefail
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
if [[ -x "$HOME/.local/bin/godot-test" ]]; then
    export GODOT_BIN="${GODOT_BIN:-$HOME/.local/bin/godot-test}"
fi

tests/run.sh
tools/mobile.py android-debug --smoke
tools/mobile.py android-bundle --smoke
PYTHONPATH=tools python3 tests/play_symbols_test.py
check_ios() {
    local config=$1 target=$2 log="builds/$2.log"
    shift 2
    tools/mobile.py "$target" "$@" | tee "$log"
    project=$(tail -1 "$log")
    [[ -d "$project" ]]
    xcodebuild -project "$project" -scheme PaperFootball -configuration "$config" \
        -destination 'generic/platform=iOS' -derivedDataPath "$PWD/builds/DerivedData" \
        CODE_SIGNING_ALLOWED=NO build >>"$log" 2>&1 || { tail -50 "$log"; exit 1; }
    app="builds/DerivedData/Build/Products/$config-iphoneos/PaperFootball.app"
    xcrun lipo -verify_arch arm64 "$app/PaperFootball"
    test -s "$app/PaperFootball.pck"
    plutil -lint "$app/Info.plist"
    echo "$config ARM64 iOS build passed"
}

check_ios Debug ios-debug --smoke
check_ios Release ios-release
