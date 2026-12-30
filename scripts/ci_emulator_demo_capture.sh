#!/usr/bin/env bash
set -uo pipefail

OUT_DIR="build/emulator_demo_output"
mkdir -p "$OUT_DIR/screenshots"
rm -f "$OUT_DIR/tour_done.flag"
: > "$OUT_DIR/tour.log"
: > "$OUT_DIR/rec_start_ms.txt"

cat > "$OUT_DIR/_watcher.py" << 'PY'
import re
import subprocess
import time
from pathlib import Path

out_dir = Path("build/emulator_demo_output")
log_file = out_dir / "tour.log"
shots_dir = out_dir / "screenshots"
done_flag = out_dir / "tour_done.flag"

rec_proc = None
ff_proc = None
ff_log_fh = None
started_rec = False
stopped_rec = False
granted_late = False
captured = set()

def clear_permissions():
    for perm in (
        "android.permission.POST_NOTIFICATIONS",
        "android.permission.ACCESS_FINE_LOCATION",
        "android.permission.ACCESS_COARSE_LOCATION",
    ):
        subprocess.run(["adb", "shell", "pm", "grant", "com.akarworks.zikirce", perm], capture_output=True, check=False)
    win = subprocess.run(["adb", "shell", "dumpsys", "window", "windows"], capture_output=True, text=True, check=False).stdout
    if "GrantPermissionsActivity" in win or "PermissionController" in win:
        subprocess.run(["adb", "shell", "input", "tap", "540", "1300"], capture_output=True, check=False)
        time.sleep(0.5)
        subprocess.run(["adb", "shell", "input", "keyevent", "66"], capture_output=True, check=False)
    if "Application Not Responding" in win or "AppNotResponding" in win:
        subprocess.run(["adb", "shell", "input", "tap", "540", "1230"], capture_output=True, check=False)
        time.sleep(0.4)

def stop_recording():
    global stopped_rec
    if stopped_rec:
        return
    stopped_rec = True
    subprocess.run(["adb", "shell", "pkill", "-2", "screenrecord"], capture_output=True, check=False)
    if rec_proc is not None and rec_proc.poll() is None:
        try:
            rec_proc.wait(timeout=5)
        except subprocess.TimeoutExpired:
            rec_proc.terminate()
            try:
                rec_proc.wait(timeout=3)
            except subprocess.TimeoutExpired:
                rec_proc.kill()
    if ff_proc is not None:
        try:
            ff_proc.wait(timeout=45)
        except subprocess.TimeoutExpired:
            ff_proc.terminate()
    if ff_log_fh is not None:
        ff_log_fh.close()

while True:
    text = log_file.read_text(encoding="utf-8", errors="ignore") if log_file.exists() else ""
    if not granted_late and "Zikirce Emulator Demo Video Tour" in text:
        granted_late = True
        clear_permissions()

    if not started_rec and "DEMO_VIDEO_START" in text:
        clear_permissions()
        started_rec = True
        (out_dir / "rec_start_ms.txt").write_text(str(int(time.time() * 1000)), encoding="utf-8")
        rec_proc = subprocess.Popen(
            ["adb", "exec-out", "screenrecord", "--output-format=h264", "--bit-rate", "6000000", "--time-limit", "120", "-"],
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
        )
        ff_log_fh = open(out_dir / "ffmpeg_rec.log", "wb")
        ff_proc = subprocess.Popen(
            [
                "ffmpeg", "-y", "-use_wallclock_as_timestamps", "1",
                "-f", "h264", "-i", "pipe:0",
                "-c:v", "libx264", "-preset", "fast", "-crf", "18",
                "-vsync", "cfr", "-r", "30", "-pix_fmt", "yuv420p",
                "-movflags", "+faststart", str(out_dir / "zikirce_emulator_demo.mp4"),
            ],
            stdin=rec_proc.stdout,
            stdout=subprocess.DEVNULL,
            stderr=ff_log_fh,
        )
        if rec_proc.stdout:
            rec_proc.stdout.close()

    if started_rec and not stopped_rec and "DEMO_VIDEO_END" in text:
        stop_recording()

    for m in re.finditer(r"DEMO_SHOT:([A-Za-z0-9_\-]+)", text):
        shot_id = m.group(1)
        if shot_id in captured:
            continue
        captured.add(shot_id)
        shot_path = shots_dir / f"{shot_id}.png"
        proc = subprocess.run(["adb", "exec-out", "screencap", "-p"], capture_output=True, check=False)
        if proc.returncode == 0 and proc.stdout:
            shot_path.write_bytes(proc.stdout)

    if done_flag.exists():
        break
    time.sleep(0.25)

stop_recording()
PY

adb shell svc power stayon true || true
adb shell wm dismiss-keyguard || true
adb shell settings put global hide_error_dialogs 1 || true
adb shell settings put secure anr_show_background 0 || true
adb shell settings put system accelerometer_rotation 0 || true
adb shell settings put system user_rotation 0 || true
adb shell am force-stop com.google.android.apps.nexuslauncher || true
adb shell settings put global sysui_demo_allowed 1 || true
adb shell am broadcast -a com.android.systemui.demo -e command clock -e hhmm 0941 || true
adb shell am broadcast -a com.android.systemui.demo -e command battery -e level 100 -e plugged false || true
adb shell am broadcast -a com.android.systemui.demo -e command network -e wifi show -e level 4 || true

flutter build apk --debug --target=integration_test/zikirce_demo_video_test.dart
adb install -r -g build/app/outputs/flutter-apk/app-debug.apk || true
adb shell pm grant com.akarworks.zikirce android.permission.POST_NOTIFICATIONS || true
adb shell pm grant com.akarworks.zikirce android.permission.ACCESS_FINE_LOCATION || true
adb shell pm grant com.akarworks.zikirce android.permission.ACCESS_COARSE_LOCATION || true

python3 -u "$OUT_DIR/_watcher.py" &
WATCHER_PID=$!

timeout 720 flutter test integration_test/zikirce_demo_video_test.dart -r expanded 2>&1 | tee "$OUT_DIR/tour.log"
DRIVE_EXIT=${PIPESTATUS[0]}

touch "$OUT_DIR/tour_done.flag"
wait "$WATCHER_PID" || true

ffprobe -v error -select_streams v:0 -show_entries stream=width,height,codec_name,r_frame_rate -show_entries format=duration,size -of default=noprint_wrappers=1 "$OUT_DIR/zikirce_emulator_demo.mp4" || true

python3 - << 'PY'
import hashlib, json, re, sys, time
from pathlib import Path

out_dir = Path("build/emulator_demo_output")
log_text = (out_dir / "tour.log").read_text(encoding="utf-8", errors="ignore")
rec_file = out_dir / "rec_start_ms.txt"
rec_start_ms = int(rec_file.read_text().strip()) if rec_file.exists() and rec_file.read_text().strip() else int(time.time() * 1000)

chapters = []
for m in re.finditer(r"DEMO_MARKER:(\{.*?\})", log_text):
    try:
        item = json.loads(m.group(1))
        s_ms = int(item.get("start_epoch_ms", rec_start_ms))
        e_ms = int(item.get("end_epoch_ms", s_ms + 3000))
        chapters.append({
            "id": item["id"],
            "title": item["title"],
            "route": item["route"],
            "start_sec": max(0.0, round((s_ms - rec_start_ms) / 1000.0 - 0.15, 2)),
            "end_sec": max(0.5, round((e_ms - rec_start_ms) / 1000.0 + 0.15, 2)),
            "screenshot": item.get("screenshot", f"{item['id']}.png"),
        })
    except Exception as exc:
        print(f"Marker skip: {exc}")

tv_ok = "DEMO_TV_RAHLE_OK" in log_text
manifest = {
    "project_id": "zikirce_",
    "branch": "capture/emulator-demo",
    "tv_rahle_captured": tv_ok,
    "chapters": chapters,
}
(out_dir / "demo_manifest.json").write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding="utf-8")

hashes = {hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted((out_dir / "screenshots").glob("*.png"))}
video = out_dir / "zikirce_emulator_demo.mp4"
mp4_size = video.stat().st_size if video.exists() else 0
has_moov = b"moov" in video.read_bytes() if video.exists() else False
print(f"chapters={len(chapters)} unique_shots={len(hashes)} mp4_bytes={mp4_size} has_moov={has_moov} tv_rahle={tv_ok}")
if len(chapters) < 6 or len(hashes) < 6 or mp4_size < 150000 or not has_moov:
    sys.exit(1)
PY
VERIFY_EXIT=$?

rm -f "$OUT_DIR/_watcher.py"
ls -la "$OUT_DIR" "$OUT_DIR/screenshots" || true
if [ "$VERIFY_EXIT" -ne 0 ]; then
  cat "$OUT_DIR/ffmpeg_rec.log" 2>/dev/null | tail -n 30 || true
  exit 1
fi
exit "${DRIVE_EXIT:-0}"
