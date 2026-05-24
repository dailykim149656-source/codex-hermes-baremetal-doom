#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
SCREENSHOT_DIR="$ROOT_DIR/artifacts/screenshots"
BUILD_LOG="$LOG_DIR/live-display_build.log"
LOG_FILE="$LOG_DIR/live-display.log"
QEMU_LOG="$LOG_DIR/live-display_qemu.log"
MONITOR_SOCK="/tmp/codex_hermes_os_doom_live_display_$$.sock"
VNC_DISPLAY=$((($$ % 40) + 40))
BUILD_DIR="$ROOT_DIR/build"
ENGINE_DIR="$BUILD_DIR/doom_kernel_compile"
SUPPORT_DIR="$BUILD_DIR/doom_kernel_live_display"
KERNEL_ELF="$BUILD_DIR/kernel_doom_live_display.elf"
LIVE_PPM="$SCREENSHOT_DIR/live-display.ppm"
LIVE_PNG="$SCREENSHOT_DIR/live-display.png"
LIVE_HTML="$SCREENSHOT_DIR/live-display.html"
LIVE_FRAME_DIR="$ROOT_DIR/artifacts/videos/live-display-frames"
mkdir -p "$LOG_DIR" "$SCREENSHOT_DIR" "$LIVE_FRAME_DIR"
rm -f "$BUILD_LOG" "$LOG_FILE" "$QEMU_LOG" "$MONITOR_SOCK" "$LIVE_PPM" "$LIVE_PNG" "$LIVE_HTML"
rm -f "$LIVE_FRAME_DIR"/*.ppm

cd "$ROOT_DIR"
make clean > "$BUILD_LOG" 2>&1
"$ROOT_DIR/tests/doom_kernel_compile_test.sh" >> "$BUILD_LOG" 2>&1
make build-freedoom >> "$BUILD_LOG" 2>&1
mkdir -p "$SUPPORT_DIR"

CFLAGS=(
  -m32
  -ffreestanding
  -fno-pie
  -fno-stack-protector
  -fno-builtin
  -fno-asynchronous-unwind-tables
  -Wall
  -Wextra
  -Werror
  -DDOOMGENERIC_RESX=320
  -DDOOMGENERIC_RESY=200
  -Iports/doomgeneric/kernel_compat/include
  -Ikernel
  -Idrivers
  -Iruntime
  -Iports/doomgeneric
  -Iports/doomgeneric/upstream/doomgeneric
)

ASFLAGS=(
  -m32
  -ffreestanding
  -fno-pie
  -fno-asynchronous-unwind-tables
  -Ikernel
)

gcc "${ASFLAGS[@]}" -DMULTIBOOT_FRAMEBUFFER -c kernel/entry.S -o "$SUPPORT_DIR/entry_live_display.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -DFREEDOOM_WAD_SMOKE -DDOOM_KERNEL_DEMO_SMOKE -c kernel/kernel.c -o "$SUPPORT_DIR/kernel_doom_live_display.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -DDOOM_PORT_KERNEL -DDOOM_PORT_KERNEL_FRAME_LOG -DDOOM_PORT_KERNEL_LIVE_DISPLAY -c ports/doomgeneric/doom_os_glue.c -o "$SUPPORT_DIR/doom_os_glue_live_display.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -DDOOM_KERNEL_LIVE_DISPLAY_SMOKE -c ports/doomgeneric/doom_kernel_demo.c -o "$SUPPORT_DIR/doom_kernel_demo_live_display.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c ports/doomgeneric/kernel_compat/libc.c -o "$SUPPORT_DIR/libc.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c ports/doomgeneric/kernel_compat/embedded_file.c -o "$SUPPORT_DIR/embedded_file.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c ports/doomgeneric/kernel_compat/w_file_embedded.c -o "$SUPPORT_DIR/w_file_embedded.o" >> "$BUILD_LOG" 2>&1

mapfile -t ENGINE_OBJS < <(find "$ENGINE_DIR" -maxdepth 1 -name '*.o' | sort)
LIBGCC="$(gcc -m32 -print-libgcc-file-name)"

ld -m elf_i386 -T linker.ld -nostdlib -z noexecstack \
  "$SUPPORT_DIR/kernel_doom_live_display.o" \
  "$SUPPORT_DIR/entry_live_display.o" \
  "$BUILD_DIR/serial.o" \
  "$BUILD_DIR/display.o" \
  "$BUILD_DIR/keyboard.o" \
  "$BUILD_DIR/timer.o" \
  "$BUILD_DIR/runtime_memory.o" \
  "$BUILD_DIR/runtime_string.o" \
  "$BUILD_DIR/runtime_malloc.o" \
  "$SUPPORT_DIR/doom_os_glue_live_display.o" \
  "$BUILD_DIR/doom_kernel_smoke.o" \
  "$BUILD_DIR/freedoom_wad.o" \
  "$BUILD_DIR/freedoom_wad_probe.o" \
  "$BUILD_DIR/freedoom2_wad.o" \
  "$SUPPORT_DIR/doom_kernel_demo_live_display.o" \
  "$SUPPORT_DIR/libc.o" \
  "$SUPPORT_DIR/embedded_file.o" \
  "$SUPPORT_DIR/w_file_embedded.o" \
  "${ENGINE_OBJS[@]}" \
  "$LIBGCC" \
  -o "$KERNEL_ELF" >> "$BUILD_LOG" 2>&1

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
  echo "QEMU_MISSING: install qemu-system-x86_64 to run live-display Doom/Freedoom demo." | tee "$LOG_FILE" >&2
  exit 4
fi

qemu-system-x86_64 \
  -kernel "$KERNEL_ELF" \
  -serial "file:$LOG_FILE" \
  -monitor "unix:$MONITOR_SOCK,server,nowait" \
  -display "vnc=127.0.0.1:${VNC_DISPLAY}" \
  -no-reboot \
  -no-shutdown \
  > "$QEMU_LOG" 2>&1 &
qemu_pid=$!

cleanup() {
  if kill -0 "$qemu_pid" >/dev/null 2>&1; then
    kill "$qemu_pid" >/dev/null 2>&1 || true
    wait "$qemu_pid" >/dev/null 2>&1 || true
  fi
  rm -f "$MONITOR_SOCK"
}
trap cleanup EXIT

for _ in $(seq 1 600); do
  if grep -q "DOOM_KERNEL_LIVE_DISPLAY_READY" "$LOG_FILE" 2>/dev/null && [[ -S "$MONITOR_SOCK" ]]; then
    break
  fi
  if grep -q "KERNEL_ABORT" "$LOG_FILE" 2>/dev/null; then
    break
  fi
  sleep 0.05
done

if ! grep -q "DOOM_KERNEL_LIVE_DISPLAY_READY" "$LOG_FILE" 2>/dev/null; then
  echo "LIVE_DISPLAY_FAIL: demo did not reach live-display-ready state." >&2
  exit 1
fi

python3 - "$MONITOR_SOCK" "$LIVE_FRAME_DIR" <<'PY'
import socket
import sys
import time
from pathlib import Path

path = sys.argv[1]
frame_dir = Path(sys.argv[2])
frame_dir.mkdir(parents=True, exist_ok=True)

def read_token(data, offset):
    length = len(data)
    while offset < length:
        value = data[offset]
        if value == ord("#"):
            while offset < length and data[offset] not in (10, 13):
                offset += 1
        elif chr(value).isspace():
            offset += 1
        else:
            break
    start = offset
    while offset < length and not chr(data[offset]).isspace():
        offset += 1
    return data[start:offset], offset

def ppm_complete(ppm):
    if not ppm.exists() or ppm.stat().st_size == 0:
        return False
    data = ppm.read_bytes()
    try:
        magic, offset = read_token(data, 0)
        width_token, offset = read_token(data, offset)
        height_token, offset = read_token(data, offset)
        maxval_token, offset = read_token(data, offset)
        if magic != b"P6" or int(maxval_token) != 255:
            return False
        if offset < len(data) and chr(data[offset]).isspace():
            offset += 1
        return len(data) >= offset + (int(width_token) * int(height_token) * 3)
    except (ValueError, IndexError):
        return False

sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
for _ in range(50):
    try:
        sock.connect(path)
        break
    except OSError:
        time.sleep(0.05)
else:
    raise SystemExit("could not connect to QEMU monitor")

sock.settimeout(2.0)
try:
    try:
        sock.recv(4096)
    except TimeoutError:
        pass
    keys = [b"up", b"left", b"spc", b"right", b"up", b"spc"]
    for index, key in enumerate(keys):
        sock.sendall(b"sendkey " + key + b"\n")
        time.sleep(0.08)
        frame = frame_dir / f"live-display-{index:03d}.ppm"
        sock.sendall(f"screendump {frame.as_posix()}\n".encode("utf-8"))
        for _ in range(200):
            if ppm_complete(frame):
                break
            time.sleep(0.05)
        else:
            raise SystemExit(f"timed out waiting for complete QEMU screendump: {frame}")
        time.sleep(0.12)
finally:
    sock.close()
PY

for _ in $(seq 1 300); do
  if grep -q "DOOM_KERNEL_LIVE_DISPLAY_OK" "$LOG_FILE" 2>/dev/null; then
    break
  fi
  if grep -q "DOOM_KERNEL_LIVE_DISPLAY_BAD\\|DOOM_KERNEL_DEMO_BAD_FRAME\\|KERNEL_EXIT_STATUS\\|KERNEL_ABORT" "$LOG_FILE" 2>/dev/null; then
    break
  fi
  sleep 0.1
done

if ! grep -q "DISPLAY_LIVE_SURFACE_OK" "$LOG_FILE" 2>/dev/null; then
  echo "LIVE_DISPLAY_FAIL: expected DISPLAY_LIVE_SURFACE_OK in artifacts/logs/live-display.log" >&2
  exit 1
fi

if ! grep -q "LIVE_DISPLAY_FRAME_CHECKSUM=0x" "$LOG_FILE" 2>/dev/null; then
  echo "LIVE_DISPLAY_FAIL: expected LIVE_DISPLAY_FRAME_CHECKSUM in artifacts/logs/live-display.log" >&2
  exit 1
fi

if ! grep -q "DOOM_KERNEL_LIVE_DISPLAY_OK" "$LOG_FILE" 2>/dev/null; then
  echo "LIVE_DISPLAY_FAIL: expected DOOM_KERNEL_LIVE_DISPLAY_OK in artifacts/logs/live-display.log" >&2
  exit 1
fi

python3 - "$MONITOR_SOCK" "$LIVE_PPM" <<'PY'
import socket
import sys
import time
from pathlib import Path

path = sys.argv[1]
ppm_path = sys.argv[2]
ppm = Path(ppm_path)

def read_token(data, offset):
    length = len(data)
    while offset < length:
        value = data[offset]
        if value == ord("#"):
            while offset < length and data[offset] not in (10, 13):
                offset += 1
        elif chr(value).isspace():
            offset += 1
        else:
            break
    start = offset
    while offset < length and not chr(data[offset]).isspace():
        offset += 1
    return data[start:offset], offset

def ppm_complete(path):
    if not path.exists() or path.stat().st_size == 0:
        return False
    data = path.read_bytes()
    try:
        magic, offset = read_token(data, 0)
        width_token, offset = read_token(data, offset)
        height_token, offset = read_token(data, offset)
        maxval_token, offset = read_token(data, offset)
        if magic != b"P6" or int(maxval_token) != 255:
            return False
        if offset < len(data) and chr(data[offset]).isspace():
            offset += 1
        return len(data) >= offset + (int(width_token) * int(height_token) * 3)
    except (ValueError, IndexError):
        return False

sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
for _ in range(50):
    try:
        sock.connect(path)
        break
    except OSError:
        time.sleep(0.05)
else:
    raise SystemExit("could not connect to QEMU monitor")

sock.settimeout(2.0)
try:
    try:
        sock.recv(4096)
    except TimeoutError:
        pass
    sock.sendall(f"screendump {ppm_path}\n".encode("utf-8"))
    for _ in range(200):
        if ppm_complete(ppm):
            break
        time.sleep(0.05)
    else:
        raise SystemExit("timed out waiting for complete QEMU screendump")
finally:
    sock.close()
PY

python3 - "$LIVE_PPM" <<'PY'
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
data = path.read_bytes()
if not data.startswith(b"P6"):
    raise SystemExit("live-display screendump is not a raw P6 PPM")

tokens = []
offset = 0
while len(tokens) < 4 and offset < len(data):
    while offset < len(data) and chr(data[offset]).isspace():
        offset += 1
    if offset < len(data) and data[offset] == ord("#"):
        while offset < len(data) and data[offset] not in (10, 13):
            offset += 1
        continue
    start = offset
    while offset < len(data) and not chr(data[offset]).isspace():
        offset += 1
    tokens.append(data[start:offset])

if len(tokens) != 4:
    raise SystemExit("bad PPM header")
width = int(tokens[1])
height = int(tokens[2])
maxval = int(tokens[3])
if maxval != 255:
    raise SystemExit("bad PPM max value")
if offset < len(data) and chr(data[offset]).isspace():
    offset += 1
pixels = data[offset:]
if len(pixels) != width * height * 3:
    raise SystemExit("bad PPM payload length")

unique = set()
sample_stride = max(3, (len(pixels) // 4096 // 3) * 3)
for i in range(0, len(pixels), sample_stride):
    unique.add(pixels[i:i + 3])
    if len(unique) > 8:
        break
if len(unique) <= 1:
    raise SystemExit("live-display screendump appears blank")
PY

python3 "$ROOT_DIR/scripts/render_demo_preview.py" "$LIVE_PPM" "$LIVE_PNG" "$LIVE_HTML" >> "$LOG_FILE"

if ! grep -q "DEMO_PREVIEW_OK" "$LOG_FILE" 2>/dev/null; then
  echo "LIVE_DISPLAY_FAIL: expected DEMO_PREVIEW_OK in artifacts/logs/live-display.log" >&2
  exit 1
fi

echo "LIVE_DISPLAY_OK"
