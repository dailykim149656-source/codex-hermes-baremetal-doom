#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
BUILD_LOG="$LOG_DIR/doom-kernel-demo_build.log"
LOG_FILE="$LOG_DIR/doom-kernel-demo.log"
QEMU_LOG="$LOG_DIR/doom-kernel-demo_qemu.log"
BUILD_DIR="$ROOT_DIR/build"
ENGINE_DIR="$BUILD_DIR/doom_kernel_compile"
SUPPORT_DIR="$BUILD_DIR/doom_kernel_demo"
KERNEL_ELF="$BUILD_DIR/kernel_doom_demo.elf"
mkdir -p "$LOG_DIR"
rm -f "$BUILD_LOG" "$LOG_FILE" "$QEMU_LOG"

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

gcc "${CFLAGS[@]}" -DFREEDOOM_WAD_SMOKE -DDOOM_KERNEL_DEMO_SMOKE -c kernel/kernel.c -o "$SUPPORT_DIR/kernel_doom_demo.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -DDOOM_PORT_KERNEL -DDOOM_PORT_KERNEL_FRAME_LOG -c ports/doomgeneric/doom_os_glue.c -o "$SUPPORT_DIR/doom_os_glue_demo.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c ports/doomgeneric/doom_kernel_demo.c -o "$SUPPORT_DIR/doom_kernel_demo.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c ports/doomgeneric/kernel_compat/libc.c -o "$SUPPORT_DIR/libc.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c ports/doomgeneric/kernel_compat/embedded_file.c -o "$SUPPORT_DIR/embedded_file.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c ports/doomgeneric/kernel_compat/w_file_embedded.c -o "$SUPPORT_DIR/w_file_embedded.o" >> "$BUILD_LOG" 2>&1

mapfile -t ENGINE_OBJS < <(find "$ENGINE_DIR" -maxdepth 1 -name '*.o' | sort)
LIBGCC="$(gcc -m32 -print-libgcc-file-name)"

ld -m elf_i386 -T linker.ld -nostdlib -z noexecstack \
  "$SUPPORT_DIR/kernel_doom_demo.o" \
  "$BUILD_DIR/entry.o" \
  "$BUILD_DIR/serial.o" \
  "$BUILD_DIR/display.o" \
  "$BUILD_DIR/keyboard.o" \
  "$BUILD_DIR/timer.o" \
  "$BUILD_DIR/runtime_memory.o" \
  "$BUILD_DIR/runtime_string.o" \
  "$BUILD_DIR/runtime_malloc.o" \
  "$SUPPORT_DIR/doom_os_glue_demo.o" \
  "$BUILD_DIR/doom_kernel_smoke.o" \
  "$BUILD_DIR/freedoom_wad.o" \
  "$BUILD_DIR/freedoom_wad_probe.o" \
  "$BUILD_DIR/freedoom2_wad.o" \
  "$SUPPORT_DIR/doom_kernel_demo.o" \
  "$SUPPORT_DIR/libc.o" \
  "$SUPPORT_DIR/embedded_file.o" \
  "$SUPPORT_DIR/w_file_embedded.o" \
  "${ENGINE_OBJS[@]}" \
  "$LIBGCC" \
  -o "$KERNEL_ELF" >> "$BUILD_LOG" 2>&1

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
  echo "QEMU_MISSING: install qemu-system-x86_64 to run Doom kernel demo smoke." | tee "$LOG_FILE" >&2
  exit 4
fi

qemu-system-x86_64 \
  -kernel "$KERNEL_ELF" \
  -serial "file:$LOG_FILE" \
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
}
trap cleanup EXIT

for _ in $(seq 1 500); do
  if grep -q "DOOM_KERNEL_DEMO_OK" "$LOG_FILE" 2>/dev/null; then
    echo "DOOM_KERNEL_DEMO_OK"
    exit 0
  fi
  if grep -q "DOOM_KERNEL_DEMO_BAD_FRAME\\|KERNEL_EXIT_STATUS\\|KERNEL_ABORT" "$LOG_FILE" 2>/dev/null; then
    break
  fi
  if ! kill -0 "$qemu_pid" >/dev/null 2>&1; then
    break
  fi
  sleep 0.1
done

echo "DOOM_KERNEL_DEMO_FAIL: expected DOOM_KERNEL_DEMO_OK in artifacts/logs/doom-kernel-demo.log" >&2
exit 1
