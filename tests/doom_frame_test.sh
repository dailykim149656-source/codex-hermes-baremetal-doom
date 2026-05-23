#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
SCREENSHOT_DIR="$ROOT_DIR/artifacts/screenshots"
LOG_FILE="$LOG_DIR/doom-frame.log"
PPM_FILE="$SCREENSHOT_DIR/doom-frame.ppm"
BUILD_DIR="$ROOT_DIR/build/doom_host"
mkdir -p "$LOG_DIR" "$SCREENSHOT_DIR" "$BUILD_DIR"
rm -f "$LOG_FILE" "$PPM_FILE" "$BUILD_DIR/doom_frame_smoke"

cd "$ROOT_DIR"

gcc -std=c99 -Wall -Wextra -Werror \
  -DDOOMGENERIC_RESX=320 \
  -DDOOMGENERIC_RESY=200 \
  -Iports/doomgeneric \
  -Iports/doomgeneric/upstream/doomgeneric \
  ports/doomgeneric/doom_os_glue.c \
  ports/doomgeneric/doom_frame_smoke.c \
  -o "$BUILD_DIR/doom_frame_smoke" \
  >> "$LOG_FILE" 2>&1

"$BUILD_DIR/doom_frame_smoke" "$PPM_FILE" >> "$LOG_FILE" 2>&1

if grep -q "DOOM_FRAME_1_OK" "$LOG_FILE" && [[ -s "$PPM_FILE" ]]; then
  echo "DOOM_FRAME_1_OK"
  exit 0
fi

echo "DOOM_FRAME_FAIL: expected DOOM_FRAME_1_OK and artifacts/screenshots/doom-frame.ppm" >&2
exit 1
