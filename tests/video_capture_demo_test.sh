#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
LOG_FILE="$LOG_DIR/video-capture-demo.log"
GIF_FILE="$ROOT_DIR/artifacts/videos/demo.gif"
REPORT="$ROOT_DIR/artifacts/video_capture_report.md"
LIVE_FRAME_DIR="$ROOT_DIR/artifacts/videos/live-display-frames"
mkdir -p "$LOG_DIR"
rm -f "$LOG_FILE" "$GIF_FILE" "$REPORT"

cd "$ROOT_DIR"
live_frame_count=0
if [ -d "$LIVE_FRAME_DIR" ]; then
  live_frame_count="$(find "$LIVE_FRAME_DIR" -maxdepth 1 -name 'live-display-*.ppm' | wc -l)"
fi

if [ ! -s "$ROOT_DIR/artifacts/screenshots/demo.ppm" ] ||
   [ ! -s "$ROOT_DIR/artifacts/screenshots/live-display.ppm" ] ||
   [ "$live_frame_count" -lt 6 ]; then
  "$ROOT_DIR/tests/public_demo_test.sh" >> "$LOG_FILE" 2>&1
fi

python3 "$ROOT_DIR/scripts/generate_demo_gif.py" "$ROOT_DIR" >> "$LOG_FILE" 2>&1

test -s "$GIF_FILE"
test -s "$REPORT"
python3 - "$GIF_FILE" "$REPORT" <<'PY'
import pathlib
import sys

gif = pathlib.Path(sys.argv[1]).read_bytes()
report = pathlib.Path(sys.argv[2]).read_text(encoding="utf-8")
if not gif.startswith(b"GIF89a"):
    raise SystemExit("demo GIF header missing")
if gif.count(b"\x21\xF9\x04") < 6:
    raise SystemExit("demo GIF does not contain the expected frame controls")
if "Frames: 6" not in report:
    raise SystemExit("video capture report missing frame count")
if "QEMU monitor screendump frames" not in report:
    raise SystemExit("video capture report is not using live QEMU screendump frames")
PY

{
  echo "VIDEO_CAPTURE_GIF=artifacts/videos/demo.gif"
  echo "VIDEO_CAPTURE_REPORT=artifacts/video_capture_report.md"
  echo "VIDEO_CAPTURE_DEMO_OK"
} | tee -a "$LOG_FILE"
