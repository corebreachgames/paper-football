#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

engine=godot
if [ "$(uname -s)" = Darwin ] && [ -x "$HOME/.local/bin/godot-test" ]; then
    engine="$HOME/.local/bin/godot-test"
fi

check() {
    if ! output=$(timeout 60 "$engine" --headless --path . "$@" 2>&1); then
        printf '%s\n' "$output" >&2
        exit 1
    fi
    if printf '%s\n' "$output" | grep -Eq 'ERROR:|Parse Error:|handle_crash'; then
        printf '%s\n' "$output" >&2
        exit 1
    fi
}

check --import
check --script res://tests/flick_test.gd
printf '%s\n' "$output" | grep -E '^Results: [1-9][0-9]* passed, 0 failed$'
check --script res://tests/flick_benchmark.gd -- --verify
printf '%s\n' "$output" | grep -q '^lift,.*17\.28$'
echo "Movement benchmark passed (96 traces)"
check --script res://tests/match_test.gd
printf '%s\n' "$output" | grep -E '^Match rules: [1-9][0-9]* complete games, 0 failures$'
check --fixed-fps 60 --script res://tests/start_menu_test.gd
printf '%s\n' "$output" | grep -E '^Start menu: 0 failures$'
check --fixed-fps 60 --script res://tests/continue_test.gd
printf '%s\n' "$output" | grep -E '^Continue: 0 failures$'
check --fixed-fps 60 --script res://tests/match_scene_test.gd
printf '%s\n' "$output" | grep -E '^Match scene: [1-9][0-9]* shots, 0 failures$'
check --fixed-fps 60 --script res://tests/bot_test.gd
printf '%s\n' "$output" | grep -E '^Bot match: 0 failures$'
for step in save reopen; do
    check --fixed-fps 60 --script res://tests/settings_test.gd -- "$step" "$$"
    printf '%s\n' "$output" | grep -E "^Settings $step: 0 failures$"
done
for fps in 30 60 120 144; do
    check --fixed-fps "$fps" --script res://tests/frame_rate_test.gd -- "$fps"
    printf '%s\n' "$output"
    printf '%s\n' "$output" | grep -q '^Frame test passed$'
done
