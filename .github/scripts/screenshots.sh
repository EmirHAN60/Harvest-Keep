#!/bin/bash
# Runs the built app in an iPhone simulator, lets the demo pilot play, and saves screenshots and a video.
set -euo pipefail
app="$1"
out="$2"
bundle=com.example.harvestkeep
mkdir -p "$out"

device=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
found = [(runtime, d["name"], d["udid"]) for runtime, ds in json.load(sys.stdin)["devices"].items()
         if "iOS" in runtime for d in ds if d["name"].startswith("iPhone")]
pro = [f for f in found if f[1].endswith(" Pro")] or found
runtime, name, udid = max(pro)
print(f"{name} on {runtime}", file=sys.stderr)
print(udid)')

xcrun simctl boot "$device"
xcrun simctl bootstatus "$device" -b
xcrun simctl install "$device" "$app"

start() { xcrun simctl launch --terminate-running-process "$device" "$bundle" "$@"; }
shot() { xcrun simctl io "$device" screenshot "$out/$1.png"; }
check_running() {
  xcrun simctl spawn "$device" launchctl list | grep -q "$bundle" || { echo "::error::The game crashed ($1)"; exit 1; }
}

start
sleep 8
shot 01-start

start -demo
sleep 3
xcrun simctl io "$device" recordVideo --codec h264 --force "$out/gameplay.mp4" &
video=$!
for second in 010 020 035 050 070 090 120 150; do
  while [ $((SECONDS)) -lt $((${began:=$SECONDS} + 10#$second)) ]; do sleep 1; done
  shot "02-play-${second}s"
done
kill -INT "$video"
wait "$video" || true
check_running "normal run"

start -demoLoss
sleep 60
shot 03-game-over
check_running "game over"

start -demo -AppleLanguages "(tr)" -AppleLocale tr_TR
sleep 25
shot 04-turkish
check_running "Turkish"
