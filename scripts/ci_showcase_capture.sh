#!/usr/bin/env bash
set -uo pipefail

PLATFORM="${1:-android}"
FEATURE_FILTER="${2:-all}"
SIM_UDID="${3:-}"

OUT_DIR="build/showcase_output"
mkdir -p "$OUT_DIR/screenshots"
rm -f "$OUT_DIR/tour_done.flag" "$OUT_DIR/rec_pid.txt"
: > "$OUT_DIR/tour.log"
: > "$OUT_DIR/rec_start_ms.txt"

cat > "$OUT_DIR/_watcher.py" << 'PY'
import re
import signal
import subprocess
import sys
import time
from pathlib import Path

platform = sys.argv[1]
sim_udid = sys.argv[2] if len(sys.argv) > 2 else ""
out_dir = Path("build/showcase_output")
log_file = out_dir / "tour.log"
shots_dir = out_dir / "screenshots"
done_flag = out_dir / "tour_done.flag"

rec_proc = None
started_rec = False
captured = set()

while True:
    text = log_file.read_text(encoding="utf-8", errors="ignore") if log_file.exists() else ""
    if not started_rec and "SHOWCASE_TOUR_START" in text:
        started_rec = True
        (out_dir / "rec_start_ms.txt").write_text(str(int(time.time() * 1000)), encoding="utf-8")
        if platform == "android":
            rec_proc = subprocess.Popen(
                ["adb", "shell", "screenrecord", "--bit-rate", "8000000", "--time-limit", "175", "/sdcard/zikirce_showcase_android.mp4"]
            )
        elif platform == "ios" and sim_udid:
            rec_proc = subprocess.Popen(
                ["xcrun", "simctl", "io", sim_udid, "recordVideo", "--codec=h264", "--force", str(out_dir / "master_showcase.mp4")]
            )

    for m in re.finditer(r"SHOWCASE_SHOT:([A-Za-z0-9_\-]+)", text):
        shot_id = m.group(1)
        if shot_id in captured:
            continue
        captured.add(shot_id)
        shot_path = shots_dir / f"{shot_id}.png"
        if platform == "android":
            proc = subprocess.run(["adb", "exec-out", "screencap", "-p"], capture_output=True, check=False)
            if proc.returncode == 0 and proc.stdout:
                shot_path.write_bytes(proc.stdout)
        elif platform == "ios" and sim_udid:
            subprocess.run(["xcrun", "simctl", "io", sim_udid, "screenshot", str(shot_path)], capture_output=True, check=False)

    if "SHOWCASE_TOUR_END" in text or done_flag.exists():
        break
    time.sleep(0.25)

if rec_proc is not None and rec_proc.poll() is None:
    if platform == "android":
        subprocess.run(["adb", "shell", "pkill", "-2", "screenrecord"], capture_output=True, check=False)
    else:
        rec_proc.send_signal(signal.SIGINT)
    try:
        rec_proc.wait(timeout=10)
    except subprocess.TimeoutExpired:
        rec_proc.terminate()
PY

if [ "$PLATFORM" = "android" ]; then
  adb shell settings put global sysui_demo_allowed 1 || true
  adb shell am broadcast -a com.android.systemui.demo -e command clock -e hhmm 0941 || true
  adb shell am broadcast -a com.android.systemui.demo -e command battery -e level 100 -e plugged false || true
  adb shell am broadcast -a com.android.systemui.demo -e command network -e wifi show -e level 4 || true

  python3 -u "$OUT_DIR/_watcher.py" android "" &
  WATCHER_PID=$!

  timeout 900 flutter test integration_test/showcase_tour_test.dart -r expanded \
    --dart-define=FEATURE_FILTER="$FEATURE_FILTER" 2>&1 | tee "$OUT_DIR/tour.log"
  DRIVE_EXIT=${PIPESTATUS[0]}

  touch "$OUT_DIR/tour_done.flag"
  wait "$WATCHER_PID" || true

  adb shell pkill -2 screenrecord || true
  sleep 4
  adb pull /sdcard/zikirce_showcase_android.mp4 "$OUT_DIR/master_showcase.mp4" || true

elif [ "$PLATFORM" = "ios" ]; then
  flutter build ios --debug --simulator --no-codesign --target=integration_test/showcase_tour_test.dart
  rm -rf build/ios/iphonesimulator/Runner.app/PlugIns/*.appex || true

  python3 -u "$OUT_DIR/_watcher.py" ios "$SIM_UDID" &
  WATCHER_PID=$!

  timeout 900 flutter test -d "$SIM_UDID" integration_test/showcase_tour_test.dart -r expanded \
    --use-application-binary=build/ios/iphonesimulator/Runner.app \
    --dart-define=FEATURE_FILTER="$FEATURE_FILTER" 2>&1 | tee "$OUT_DIR/tour.log"
  DRIVE_EXIT=${PIPESTATUS[0]}

  touch "$OUT_DIR/tour_done.flag"
  wait "$WATCHER_PID" || true
  sleep 3
fi

python3 - "$PLATFORM" << 'PY'
import json, re, sys, time
from pathlib import Path

platform = sys.argv[1]
out_dir = Path("build/showcase_output")
log_text = (out_dir / "tour.log").read_text(encoding="utf-8", errors="ignore")
rec_file = out_dir / "rec_start_ms.txt"
rec_start_ms = int(rec_file.read_text().strip()) if rec_file.exists() and rec_file.read_text().strip() else int(time.time() * 1000)

chapters = []
for m in re.finditer(r"SHOWCASE_MARKER:(\{.*?\})", log_text):
    try:
        item = json.loads(m.group(1))
        s_ms = int(item.get("start_epoch_ms", rec_start_ms))
        e_ms = int(item.get("end_epoch_ms", s_ms + 4000))
        start_sec = max(0.0, round((s_ms - rec_start_ms) / 1000.0 - 0.2, 2))
        end_sec = max(start_sec + 1.5, round((e_ms - rec_start_ms) / 1000.0 + 0.2, 2))
        chapters.append({
            "id": item["id"],
            "title": item["title"],
            "route": item["route"],
            "start_sec": start_sec,
            "end_sec": end_sec,
            "screenshot": item.get("screenshot", f"{item['id']}.png"),
        })
    except Exception as exc:
        print(f"Marker parse skip: {exc}")

manifest = {
    "project_id": "zikirce_",
    "version_tag": "v2.5.1_b73",
    "platform": platform,
    "chapters": chapters,
}
(out_dir / "showcase_manifest.json").write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding="utf-8")
print(f"Generated {platform} manifest with {len(chapters)} chapters")
if not chapters:
    sys.exit(1)
PY
MANIFEST_EXIT=$?

rm -f "$OUT_DIR/_watcher.py"
ls -la "$OUT_DIR" "$OUT_DIR/screenshots" || true
if [ ! -s "$OUT_DIR/master_showcase.mp4" ] || [ "$MANIFEST_EXIT" -ne 0 ]; then
  exit 1
fi
exit "${DRIVE_EXIT:-0}"
