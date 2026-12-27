#!/bin/bash
# Runs the built app in an iPhone simulator, lets the demo pilot play, and saves screenshots.
set -euo pipefail
app="$1"
out="$2"
bundle=com.example.harvestkeep
failed=0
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
  # Read the whole list first: `grep -q` on a live pipe kills launchctl and looks like a crash.
  local running
  running=$(xcrun simctl spawn "$device" launchctl list)
  grep -q "$bundle" <<< "$running" || { echo "::error::The game crashed ($1)"; failed=1; show_crash; }
}
# Prints the reason and the crashed thread of the newest crash report.
show_crash() {
  local report="" tries
  # Slow Macs need a while to write the report. Without one, `ls` fails, which must not end the whole script.
  for tries in 1 2 3 4 5 6; do
    sleep 10
    report=$(ls -t ~/Library/Logs/DiagnosticReports/HarvestKeep*.ips 2>/dev/null | head -1 || true)
    [ -z "$report" ] || break
  done
  if [ -z "$report" ]; then
    echo "No crash report found. What iOS said about the game:"
    xcrun simctl spawn "$device" log show --last 5m --style compact \
      --predicate '(process == "SpringBoard" OR process == "runningboardd" OR process == "launchd_sim") AND eventMessage CONTAINS "'"$bundle"'" AND (eventMessage CONTAINS[c] "exit" OR eventMessage CONTAINS[c] "terminat" OR eventMessage CONTAINS[c] "kill")' \
      | tail -25 | cut -c1-400 || true
    return 0
  fi
  python3 - "$report" <<'PY' || true
import json, sys
_, body = open(sys.argv[1]).read().split("\n", 1)
report = json.loads(body)
images = report.get("usedImages", [])
print("CRASH", report.get("exception"), report.get("termination"), report.get("asi"))
def show(frames):
    for frame in frames[:30]:
        print("  ", images[frame["imageIndex"]].get("name"), frame.get("symbol"), frame.get("sourceFile", ""), frame.get("sourceLine", ""))
show(report.get("lastExceptionBacktrace", []))
print("CRASHED THREAD")
show(report["threads"][report.get("faultingThread", 0)]["frames"])
PY
}
show_logs() {
  xcrun simctl spawn "$device" log show --last 15m --info --style compact \
    --predicate 'subsystem == "HarvestKeep"' | tail -40 || true
}
trap show_logs EXIT

# The first launch on a fresh simulator can stall for over a minute, so warm up before taking pictures.
start
sleep 45
start -demo
sleep 12
shot 01-wave-1
sleep 58
shot 02-wave-4
check_running "normal run"

stage() { local name=$1 wave=$2 castle=$3; shift 3; start -demo -demoWave "$wave" -demoCastle "$castle" "$@"; sleep 14; shot "$name"; check_running "$name"; }
stage 03-wave-8-castle-3 8 3
stage 04-wave-11-castle-4 11 4 -demoVillage 1
stage 05-wave-21-castle-5 21 5 -demoVillage 3
stage 09-rain-wave-31 31 6 -demoVillage 3 -demoRain
stage 23-second-farmer 30 6 -demoVillage 3
stage 18-rain-wave-1 1 1 -demoRain
stage 20-attack 14 4 -demoVillage 2 -demoAttack
stage 21-controlling 14 4 -demoVillage 2 -demoControl
start -demo -demoWave 10 -demoCastle 3 -demoVillage 1; sleep 6; shot 19-boss-summon; sleep 6; shot 19-boss
stage 06-wave-31-castle-6 31 6
stage 07-wave-41-castle-6 41 6 -demoVillage 3
start -demo -demoCastle 2; sleep 10; shot 08-castle-2

start -demo -demoShop; sleep 8; shot 10-shop
start -demo -demoSkill frost; sleep 12; shot 11-skill
start -demo -demoExtras; sleep 14; shot 24-shop-extras
start -demo -demoGift; sleep 12; shot 25-daily-gift
start -demo -demoSettings; sleep 8; shot 26-settings
start -demo -demoWave 14 -demoCastle 5 -demoVillage 2 -demoSkins; sleep 14; shot 27-skins
check_running "shop, gift and skins"
start -demoLoss -demoLastStand; sleep 40; shot 12-last-stand
start -demoLoss; sleep 50; shot 13-game-over
start -demo -demoWave 11 -demoCastle 4 -AppleLanguages "(tr)" -AppleLocale tr_TR; sleep 14; shot 14-turkish
start -demoLoss -demoLastStand -AppleLanguages "(tr)" -AppleLocale tr_TR; sleep 40; shot 15-last-stand-turkish
check_running "cards"

start -demoLoss -demoVideo; sleep 50; shot 17-video
check_running "video"

# Loses, taps Replay and should land on Google's test ad.
start -demoLoss -demoAds
for second in 40 50 60; do sleep $((second == 40 ? 40 : 10)); shot "16-ad-${second}s"; done
check_running "ads"

# A crash doesn't stop the other pictures, but it still fails the run.
exit "$failed"
