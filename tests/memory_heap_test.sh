#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
BUILD_LOG="$LOG_DIR/memory-heap_build.log"
LOG_FILE="$LOG_DIR/memory-heap.log"
QEMU_LOG="$LOG_DIR/memory-heap_qemu.log"
BUILD_DIR="$ROOT_DIR/build"
SUPPORT_DIR="$BUILD_DIR/memory_heap_smoke"
KERNEL_ELF="$BUILD_DIR/kernel_memory_heap.elf"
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
gcc "${CFLAGS[@]}" -DMEMORY_HEAP_SMOKE -c kernel/kernel.c -o "$SUPPORT_DIR/kernel_memory_heap.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c kernel/serial.c -o "$SUPPORT_DIR/serial.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c kernel/memory_map.c -o "$SUPPORT_DIR/memory_map.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c kernel/memory_heap.c -o "$SUPPORT_DIR/memory_heap.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c runtime/memory.c -o "$SUPPORT_DIR/runtime_memory.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c runtime/string.c -o "$SUPPORT_DIR/runtime_string.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c runtime/malloc.c -o "$SUPPORT_DIR/runtime_malloc.o" >> "$BUILD_LOG" 2>&1

ld -m elf_i386 -T linker.ld -nostdlib -z noexecstack \
  "$SUPPORT_DIR/kernel_memory_heap.o" \
  "$SUPPORT_DIR/entry.o" \
  "$SUPPORT_DIR/serial.o" \
  "$SUPPORT_DIR/memory_map.o" \
  "$SUPPORT_DIR/memory_heap.o" \
  "$SUPPORT_DIR/runtime_memory.o" \
  "$SUPPORT_DIR/runtime_string.o" \
  "$SUPPORT_DIR/runtime_malloc.o" \
  -o "$KERNEL_ELF" >> "$BUILD_LOG" 2>&1

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
  echo "MEMORY_HEAP_MISSING: install qemu-system-x86_64 to run memory-heap smoke." | tee "$LOG_FILE" >&2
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
  if grep -E -q "KERNEL_ABORT|KERNEL_ASSERT_FAIL|KERNEL_EXIT_STATUS|BOOT_BAD_MAGIC|MEMORY_HEAP_BAD|MEMORY_MAP_BAD|Triple fault|triple fault|qemu: fatal|CPU Reset|check_exception" "$LOG_FILE" "$QEMU_LOG" 2>/dev/null; then
    echo "MEMORY_HEAP_FAIL: failure marker found in artifacts/logs/memory-heap.log or memory-heap_qemu.log" >&2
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
      echo "MEMORY_HEAP_FAIL: QEMU exited before marker $marker" >&2
      exit 1
    fi
    sleep 0.05
  done
  echo "MEMORY_HEAP_FAIL: missing marker $marker in artifacts/logs/memory-heap.log" >&2
  exit 1
}

wait_for_marker "MEMORY_HEAP_OK" 240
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
    "MEMORY_HEAP_SMOKE_START",
    "MEMORY_HEAP_SOURCE=MULTIBOOT",
    "MEMORY_HEAP_ALIGNED_OK",
    "MEMORY_HEAP_OOM_OK",
    "MEMORY_HEAP_OK",
]
missing = [line for line in required if line not in lines]
if missing:
    raise SystemExit(f"missing memory-heap markers: {missing!r}")

def hex_value(marker: str) -> int:
    match = re.search(rf"{marker}=(0x[0-9A-F]+)", text)
    if match is None:
        raise SystemExit(f"missing {marker}")
    return int(match.group(1), 16)

kernel_end = hex_value("MEMORY_HEAP_KERNEL_END")
base = hex_value("MEMORY_HEAP_BASE")
size = hex_value("MEMORY_HEAP_SIZE")
allocs = [
    hex_value("MEMORY_HEAP_ALLOC_A"),
    hex_value("MEMORY_HEAP_ALLOC_B"),
    hex_value("MEMORY_HEAP_ALLOC_C"),
]

if base < kernel_end:
    raise SystemExit("heap base overlaps kernel end")
if base % 0x1000 != 0:
    raise SystemExit("heap base is not 4KiB aligned")
if size != 0x10000:
    raise SystemExit("unexpected heap smoke size")
if allocs != sorted(allocs):
    raise SystemExit("allocations are not monotonic")
if any(addr < base or addr >= base + size for addr in allocs):
    raise SystemExit("allocation outside selected heap")
if any(addr % 8 != 0 for addr in allocs):
    raise SystemExit("allocation is not 8-byte aligned")
PY

echo "MEMORY_HEAP_OK"
