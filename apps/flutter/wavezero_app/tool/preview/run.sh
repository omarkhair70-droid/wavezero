#!/usr/bin/env bash
set -euo pipefail
test "${GITHUB_ACTIONS:-}" = true
export PATH="$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
image='system-images;android-34;default;x86_64'
sdkmanager "emulator" "$image" >/dev/null
echo no | avdmanager create avd --name WzCI --package "$image" --device pixel_6
emulator -avd WzCI -no-audio -no-window -no-boot-anim -no-snapshot -gpu swiftshader -memory 3072 > "$RUNNER_TEMP/emulator.log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
timeout 200 adb -e wait-for-device || { tail -40 "$RUNNER_TEMP/emulator.log"; exit 1; }
for i in {1..120}; do
  if [[ $(adb -e shell getprop sys.boot_completed | tr -d '\r') == 1 ]]; then break; fi
  sleep 2
done
adb -e shell input keyevent 82
python3 tool/preview/emulator.py
