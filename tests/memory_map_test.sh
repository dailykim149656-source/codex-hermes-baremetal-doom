#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
BUILD_LOG="$LOG_DIR/memory-map_build.log"
LOG_FILE="$LOG_DIR/memory-map.log"
QEMU_LOG="$LOG_DIR/memory-map_qemu.log"
BUILD_DIR="$ROOT_DIR/build"
SUPPORT_DIR="$BUILD_DIR/memory_map_smoke"
KERNEL_ELF="$BUILD_DIR/kernel_memory_map.elf"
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
gcc "${CFLAGS[@]}" -DMEMORY_MAP_SMOKE -c kernel/kernel.c -o "$SUPPORT_DIR/kernel_memory_map.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c kernel/serial.c -o "$SUPPORT_DIR/serial.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c kernel/memory_map.c -o "$SUPPORT_DIR/memory_map.o" >> "$BUILD_LOG" 2>&1

ld -m elf_i386 -T linker.ld -nostdlib -z noexecstack \
  "$SUPPORT_DIR/kernel_memory_map.o" \
  "$SUPPORT_DIR/entry.o" \
  "$SUPPORT_DIR/serial.o" \
  "$SUPPORT_DIR/memory_map.o" \
  -o "$KERNEL_ELF" >> "$BUILD_LOG" 2>&1

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
  echo "MEMORY_MAP_MISSING: install qemu-system-x86_64 to run memory-map smoke." | tee "$LOG_FILE" >&2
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
  if grep -E -q "KERNEL_ABORT|KERNEL_ASSERT_FAIL|KERNEL_EXIT_STATUS|BOOT_BAD_MAGIC|MEMORY_MAP_BAD|Triple fault|triple fault|qemu: fatal|CPU Reset|check_exception" "$LOG_FILE" "$QEMU_LOG" 2>/dev/null; then
    echo "MEMORY_MAP_FAIL: failure marker found in artifacts/logs/memory-map.log or memory-map_qemu.log" >&2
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
      echo "MEMORY_MAP_FAIL: QEMU exited before marker $marker" >&2
      exit 1
    fi
    sleep 0.05
  done
  echo "MEMORY_MAP_FAIL: missing marker $marker in artifacts/logs/memory-map.log" >&2
  exit 1
}

wait_for_marker "MEMORY_MAP_OK" 240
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
    "MEMORY_MAP_SMOKE_START",
    "MEMORY_MAP_KERNEL_RESERVED_OK",
    "MEMORY_MAP_OK",
]
missing = [line for line in required if line not in lines]
if missing:
    raise SystemExit(f"missing memory-map markers: {missing!r}")

def hex_value(marker: str) -> int:
    match = re.search(rf"{marker}=(0x[0-9A-F]+)", text)
    if match is None:
        raise SystemExit(f"missing {marker}")
    return int(match.group(1), 16)

if hex_value("MULTIBOOT_MAGIC") != 0x2BADB002:
    raise SystemExit("bad multiboot magic")
if hex_value("MEMORY_MAP_INFO_ADDR") == 0:
    raise SystemExit("missing multiboot info pointer")
flags = hex_value("MEMORY_MAP_FLAGS")
if (flags & 0x1) == 0:
    raise SystemExit("multiboot lower/upper memory flag missing")
if hex_value("MEMORY_MAP_MEM_LOWER_KB") == 0:
    raise SystemExit("mem_lower is zero")
if hex_value("MEMORY_MAP_MEM_UPPER_KB") == 0:
    raise SystemExit("mem_upper is zero")
if hex_value("MEMORY_MAP_ENTRY_COUNT") == 0:
    raise SystemExit("entry count is zero")
if hex_value("MEMORY_MAP_AVAILABLE_COUNT") == 0:
    raise SystemExit("available count is zero")

if "MEMORY_MAP_SOURCE=MULTIBOOT" in lines:
    if hex_value("MEMORY_MAP_MMAP_ADDR") == 0:
        raise SystemExit("mmap addr is zero")
    if hex_value("MEMORY_MAP_MMAP_LENGTH") == 0:
        raise SystemExit("mmap length is zero")
elif "MEMORY_MAP_SOURCE=FALLBACK" not in lines:
    raise SystemExit("missing memory-map source marker")

entries = re.findall(
    r"MEMORY_MAP_ENTRY index=(0x[0-9A-F]+) base=(0x[0-9A-F]+) "
    r"length=(0x[0-9A-F]+) type=(0x[0-9A-F]+)",
    text,
)
if not entries:
    raise SystemExit("missing memory-map entries")
if not any(int(length, 16) > 0 and int(kind, 16) == 1 for _, _, length, kind in entries):
    raise SystemExit("missing usable memory-map entry")
PY

echo "MEMORY_MAP_OK"
