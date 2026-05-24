#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
BUILD_LOG="$LOG_DIR/file-layer_build.log"
LOG_FILE="$LOG_DIR/file-layer.log"
QEMU_LOG="$LOG_DIR/file-layer_qemu.log"
BUILD_DIR="$ROOT_DIR/build"
SUPPORT_DIR="$BUILD_DIR/file_layer_smoke"
KERNEL_ELF="$BUILD_DIR/kernel_file_layer.elf"
mkdir -p "$LOG_DIR"
rm -f "$BUILD_LOG" "$LOG_FILE" "$QEMU_LOG"

cd "$ROOT_DIR"
make clean > "$BUILD_LOG" 2>&1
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
  -DDOOM_PORT_KERNEL
  -Iports/doomgeneric/kernel_compat/include
  -Iports/doomgeneric/kernel_compat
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

gcc "${ASFLAGS[@]}" -c kernel/entry.S -o "$SUPPORT_DIR/entry.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -DFILE_LAYER_SMOKE -c kernel/kernel.c -o "$SUPPORT_DIR/kernel_file_layer.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c kernel/serial.c -o "$SUPPORT_DIR/serial.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c runtime/memory.c -o "$SUPPORT_DIR/runtime_memory.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c runtime/string.c -o "$SUPPORT_DIR/runtime_string.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c ports/doomgeneric/kernel_compat/embedded_file.c -o "$SUPPORT_DIR/embedded_file.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c ports/doomgeneric/kernel_compat/libc.c -o "$SUPPORT_DIR/libc.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c ports/doomgeneric/kernel_compat/file_smoke.c -o "$SUPPORT_DIR/file_smoke.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c tests/support/freedoom_wad_stub.c -o "$SUPPORT_DIR/freedoom_wad_stub.o" >> "$BUILD_LOG" 2>&1

LIBGCC="$(gcc -m32 -print-libgcc-file-name)"

ld -m elf_i386 -T linker.ld -nostdlib -z noexecstack \
  "$SUPPORT_DIR/kernel_file_layer.o" \
  "$SUPPORT_DIR/entry.o" \
  "$SUPPORT_DIR/serial.o" \
  "$SUPPORT_DIR/runtime_memory.o" \
  "$SUPPORT_DIR/runtime_string.o" \
  "$SUPPORT_DIR/embedded_file.o" \
  "$SUPPORT_DIR/libc.o" \
  "$SUPPORT_DIR/file_smoke.o" \
  "$SUPPORT_DIR/freedoom_wad_stub.o" \
  "$LIBGCC" \
  -o "$KERNEL_ELF" >> "$BUILD_LOG" 2>&1

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
  echo "FILE_LAYER_MISSING: install qemu-system-x86_64 to run file-layer smoke." | tee "$LOG_FILE" >&2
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

fail_if_bad_marker() {
  if grep -E -q "KERNEL_ABORT|KERNEL_ASSERT_FAIL|KERNEL_EXIT_STATUS|BOOT_BAD_MAGIC|FILE_LAYER_BAD|Triple fault|triple fault|qemu: fatal|CPU Reset|check_exception" "$LOG_FILE" "$QEMU_LOG" 2>/dev/null; then
    echo "FILE_LAYER_FAIL: failure marker found in artifacts/logs/file-layer.log or file-layer_qemu.log" >&2
    exit 1
  fi
}

wait_for_marker() {
  local marker="$1"
  local attempts="$2"
  for _ in $(seq 1 "$attempts"); do
    fail_if_bad_marker
    if grep -q "$marker" "$LOG_FILE" 2>/dev/null; then
      return 0
    fi
    if ! kill -0 "$qemu_pid" >/dev/null 2>&1; then
      echo "FILE_LAYER_FAIL: QEMU exited before marker $marker" >&2
      exit 1
    fi
    sleep 0.05
  done
  echo "FILE_LAYER_FAIL: missing marker $marker in artifacts/logs/file-layer.log" >&2
  exit 1
}

wait_for_marker "FILE_LAYER_OK" 240
fail_if_bad_marker

python3 - "$LOG_FILE" <<'PY'
import pathlib
import re
import sys

text = pathlib.Path(sys.argv[1]).read_text(errors="ignore")
lines = set(text.splitlines())
required = [
    "KERNEL_START",
    "BOOT_OK",
    "FILE_LAYER_SMOKE_START",
    "FILE_LAYER_CONFIG_OPEN_OK",
    "FILE_LAYER_SAVE_READBACK_OK",
    "FILE_LAYER_VOLATILE_ONLY",
    "FILE_LAYER_OK",
]
missing = [line for line in required if line not in lines]
if missing:
    raise SystemExit(f"missing file-layer markers: {missing!r}")

def hex_value(marker: str) -> int:
    match = re.search(rf"{marker}=(0x[0-9A-F]+)", text)
    if match is None:
        raise SystemExit(f"missing {marker}")
    return int(match.group(1), 16)

if hex_value("FILE_LAYER_CONFIG_BYTES") == 0:
    raise SystemExit("config file was empty")
if hex_value("FILE_LAYER_CONFIG_CHECKSUM") == 0:
    raise SystemExit("config checksum was zero")
if hex_value("FILE_LAYER_SAVE_WRITE_BYTES") != 0xC:
    raise SystemExit("unexpected save write/readback byte count")
if hex_value("FILE_LAYER_SAVE_CHECKSUM") == 0:
    raise SystemExit("save checksum was zero")
PY

echo "FILE_LAYER_OK"
