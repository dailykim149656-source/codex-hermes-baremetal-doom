#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
BUILD_LOG="$LOG_DIR/paging_build.log"
LOG_FILE="$LOG_DIR/paging.log"
QEMU_LOG="$LOG_DIR/paging_qemu.log"
BUILD_DIR="$ROOT_DIR/build"
SUPPORT_DIR="$BUILD_DIR/paging_smoke"
KERNEL_ELF="$BUILD_DIR/kernel_paging.elf"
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
gcc "${CFLAGS[@]}" -DPAGING_SMOKE -c kernel/kernel.c -o "$SUPPORT_DIR/kernel_paging.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c kernel/serial.c -o "$SUPPORT_DIR/serial.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c kernel/paging.c -o "$SUPPORT_DIR/paging.o" >> "$BUILD_LOG" 2>&1

ld -m elf_i386 -T linker.ld -nostdlib -z noexecstack \
  "$SUPPORT_DIR/kernel_paging.o" \
  "$SUPPORT_DIR/entry.o" \
  "$SUPPORT_DIR/serial.o" \
  "$SUPPORT_DIR/paging.o" \
  -o "$KERNEL_ELF" >> "$BUILD_LOG" 2>&1

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
  echo "PAGING_MISSING: install qemu-system-x86_64 to run paging smoke." | tee "$LOG_FILE" >&2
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
  if grep -E -q "KERNEL_ABORT|KERNEL_ASSERT_FAIL|KERNEL_EXIT_STATUS|BOOT_BAD_MAGIC|PAGING_BAD|Triple fault|triple fault|qemu: fatal|CPU Reset|check_exception" "$LOG_FILE" "$QEMU_LOG" 2>/dev/null; then
    echo "PAGING_FAIL: failure marker found in artifacts/logs/paging.log or paging_qemu.log" >&2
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
      echo "PAGING_FAIL: QEMU exited before marker $marker" >&2
      exit 1
    fi
    sleep 0.05
  done
  echo "PAGING_FAIL: missing marker $marker in artifacts/logs/paging.log" >&2
  exit 1
}

wait_for_marker "PAGING_OK" 240
fail_if_bad_marker

python3 - "$LOG_FILE" <<'PY'
import pathlib
import re
import sys

text = pathlib.Path(sys.argv[1]).read_text(errors="ignore")
required = [
    "KERNEL_START",
    "BOOT_OK",
    "PAGING_SMOKE_START",
    "PAGING_ENABLED_OK",
    "PAGING_IDENTITY_WRITE_OK",
    "PAGING_OK",
]
missing = [marker for marker in required if marker not in text]
if missing:
    raise SystemExit(f"missing paging markers: {missing!r}")

def hex_value(marker: str) -> int:
    match = re.search(rf"{marker}=(0x[0-9A-F]+)", text)
    if match is None:
        raise SystemExit(f"missing {marker}")
    return int(match.group(1), 16)

if hex_value("PAGING_IDENTITY_BASE") != 0:
    raise SystemExit("identity map base was not zero")
if hex_value("PAGING_IDENTITY_BYTES") < 0x400000:
    raise SystemExit("identity map is smaller than 4MiB")
if hex_value("PAGING_DIRECTORY") % 0x1000 != 0:
    raise SystemExit("page directory is not 4KiB-aligned")
if hex_value("PAGING_TABLE0") % 0x1000 != 0:
    raise SystemExit("page table is not 4KiB-aligned")
PY

echo "PAGING_OK"
