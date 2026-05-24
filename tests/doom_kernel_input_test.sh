#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
BUILD_LOG="$LOG_DIR/doom-kernel-input_build.log"
LOG_FILE="$LOG_DIR/doom-kernel-input.log"
QEMU_LOG="$LOG_DIR/doom-kernel-input_qemu.log"
MONITOR_SOCK="/tmp/codex_hermes_os_doom_input_demo_$$.sock"
BUILD_DIR="$ROOT_DIR/build"
ENGINE_DIR="$BUILD_DIR/doom_kernel_compile"
SUPPORT_DIR="$BUILD_DIR/doom_kernel_input"
KERNEL_ELF="$BUILD_DIR/kernel_doom_input.elf"
mkdir -p "$LOG_DIR"
rm -f "$BUILD_LOG" "$LOG_FILE" "$QEMU_LOG" "$MONITOR_SOCK"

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

gcc "${CFLAGS[@]}" -DFREEDOOM_WAD_SMOKE -DDOOM_KERNEL_DEMO_SMOKE -c kernel/kernel.c -o "$SUPPORT_DIR/kernel_doom_input.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -DDOOM_PORT_KERNEL -DDOOM_PORT_KERNEL_FRAME_LOG -c ports/doomgeneric/doom_os_glue.c -o "$SUPPORT_DIR/doom_os_glue_input.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -DDOOM_KERNEL_INPUT_SMOKE -c ports/doomgeneric/doom_kernel_demo.c -o "$SUPPORT_DIR/doom_kernel_demo_input.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c ports/doomgeneric/kernel_compat/libc.c -o "$SUPPORT_DIR/libc.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c ports/doomgeneric/kernel_compat/embedded_file.c -o "$SUPPORT_DIR/embedded_file.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c ports/doomgeneric/kernel_compat/w_file_embedded.c -o "$SUPPORT_DIR/w_file_embedded.o" >> "$BUILD_LOG" 2>&1

mapfile -t ENGINE_OBJS < <(find "$ENGINE_DIR" -maxdepth 1 -name '*.o' | sort)
LIBGCC="$(gcc -m32 -print-libgcc-file-name)"

ld -m elf_i386 -T linker.ld -nostdlib -z noexecstack \
  "$SUPPORT_DIR/kernel_doom_input.o" \
  "$BUILD_DIR/entry.o" \
  "$BUILD_DIR/serial.o" \
  "$BUILD_DIR/display.o" \
  "$BUILD_DIR/keyboard.o" \
  "$BUILD_DIR/timer.o" \
  "$BUILD_DIR/runtime_memory.o" \
  "$BUILD_DIR/runtime_string.o" \
  "$BUILD_DIR/runtime_malloc.o" \
  "$SUPPORT_DIR/doom_os_glue_input.o" \
  "$BUILD_DIR/doom_kernel_smoke.o" \
  "$BUILD_DIR/freedoom_wad.o" \
  "$BUILD_DIR/freedoom_wad_probe.o" \
  "$BUILD_DIR/freedoom2_wad.o" \
  "$SUPPORT_DIR/doom_kernel_demo_input.o" \
  "$SUPPORT_DIR/libc.o" \
  "$SUPPORT_DIR/embedded_file.o" \
  "$SUPPORT_DIR/w_file_embedded.o" \
  "${ENGINE_OBJS[@]}" \
  "$LIBGCC" \
  -o "$KERNEL_ELF" >> "$BUILD_LOG" 2>&1

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
  echo "QEMU_MISSING: install qemu-system-x86_64 to run Doom kernel input smoke." | tee "$LOG_FILE" >&2
  exit 4
fi

qemu-system-x86_64 \
  -kernel "$KERNEL_ELF" \
  -serial "file:$LOG_FILE" \
  -monitor "unix:$MONITOR_SOCK,server,nowait" \
  -display none \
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

for _ in $(seq 1 500); do
  if grep -q "DOOM_KERNEL_INPUT_READY" "$LOG_FILE" 2>/dev/null && [[ -S "$MONITOR_SOCK" ]]; then
    break
  fi
  sleep 0.05
done

if ! grep -q "DOOM_KERNEL_INPUT_READY" "$LOG_FILE" 2>/dev/null; then
  echo "DOOM_KERNEL_INPUT_FAIL: demo did not reach input-ready state." >&2
  exit 1
fi

python3 - "$MONITOR_SOCK" <<'PY'
import socket
import sys
import time

path = sys.argv[1]
sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
for _ in range(50):
    try:
        sock.connect(path)
        break
    except OSError:
        time.sleep(0.05)
else:
    raise SystemExit("could not connect to QEMU monitor")

sock.settimeout(1.0)
try:
    try:
        sock.recv(4096)
    except TimeoutError:
        pass
    sock.sendall(b"sendkey up\n")
    time.sleep(0.1)
finally:
    sock.close()
PY

for _ in $(seq 1 160); do
  if grep -q "DOOM_KERNEL_INPUT_OK" "$LOG_FILE" 2>/dev/null; then
    echo "DOOM_KERNEL_INPUT_OK"
    exit 0
  fi
  if grep -q "DOOM_KERNEL_INPUT_BAD\\|KERNEL_EXIT_STATUS\\|KERNEL_ABORT" "$LOG_FILE" 2>/dev/null; then
    break
  fi
  sleep 0.05
done

echo "DOOM_KERNEL_INPUT_FAIL: expected DOOM_KERNEL_INPUT_OK in artifacts/logs/doom-kernel-input.log" >&2
exit 1
