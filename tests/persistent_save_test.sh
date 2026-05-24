#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
BUILD_LOG="$LOG_DIR/persistent-save_build.log"
LOG_FILE="$LOG_DIR/persistent-save.log"
PASS1_LOG="$LOG_DIR/persistent-save_pass1.log"
PASS2_LOG="$LOG_DIR/persistent-save_pass2.log"
PASS1_QEMU_LOG="$LOG_DIR/persistent-save_pass1_qemu.log"
PASS2_QEMU_LOG="$LOG_DIR/persistent-save_pass2_qemu.log"
BUILD_DIR="$ROOT_DIR/build"
SUPPORT_DIR="$BUILD_DIR/persistent_save_smoke"
KERNEL_ELF="$BUILD_DIR/kernel_persistent_save.elf"
DISK_IMAGE="$BUILD_DIR/persistent-save.img"
mkdir -p "$LOG_DIR"
rm -f "$BUILD_LOG" "$LOG_FILE" "$PASS1_LOG" "$PASS2_LOG" "$PASS1_QEMU_LOG" "$PASS2_QEMU_LOG"

cd "$ROOT_DIR"
make clean > "$BUILD_LOG" 2>&1
mkdir -p "$SUPPORT_DIR"
dd if=/dev/zero of="$DISK_IMAGE" bs=1M count=1 >> "$BUILD_LOG" 2>&1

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
gcc "${CFLAGS[@]}" -DPERSISTENT_SAVE_SMOKE -c kernel/kernel.c -o "$SUPPORT_DIR/kernel_persistent_save.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c kernel/serial.c -o "$SUPPORT_DIR/serial.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c kernel/persistent_save.c -o "$SUPPORT_DIR/persistent_save.o" >> "$BUILD_LOG" 2>&1

ld -m elf_i386 -T linker.ld -nostdlib -z noexecstack \
  "$SUPPORT_DIR/kernel_persistent_save.o" \
  "$SUPPORT_DIR/entry.o" \
  "$SUPPORT_DIR/serial.o" \
  "$SUPPORT_DIR/persistent_save.o" \
  -o "$KERNEL_ELF" >> "$BUILD_LOG" 2>&1

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
  echo "PERSIST_SAVE_MISSING: install qemu-system-x86_64 to run persistent save smoke." | tee "$LOG_FILE" >&2
  exit 4
fi

fail_if_bad_marker() {
  local serial_log="$1"
  local qemu_log="$2"
  if grep -E -q "KERNEL_ABORT|KERNEL_ASSERT_FAIL|KERNEL_EXIT_STATUS|BOOT_BAD_MAGIC|PERSIST_SAVE_BAD|Triple fault|triple fault|qemu: fatal|CPU Reset|check_exception" "$serial_log" "$qemu_log" 2>/dev/null; then
    echo "PERSIST_SAVE_FAIL: failure marker found in $serial_log or $qemu_log" >&2
    exit 1
  fi
}

wait_for_marker() {
  local qemu_pid="$1"
  local serial_log="$2"
  local qemu_log="$3"
  local marker="$4"
  local attempts="$5"
  for _ in $(seq 1 "$attempts"); do
    fail_if_bad_marker "$serial_log" "$qemu_log"
    if grep -q "$marker" "$serial_log" 2>/dev/null; then
      return 0
    fi
    if ! kill -0 "$qemu_pid" >/dev/null 2>&1; then
      echo "PERSIST_SAVE_FAIL: QEMU exited before marker $marker" >&2
      exit 1
    fi
    sleep 0.05
  done
  echo "PERSIST_SAVE_FAIL: missing marker $marker in $serial_log" >&2
  exit 1
}

run_pass() {
  local serial_log="$1"
  local qemu_log="$2"
  local marker="$3"

  qemu-system-x86_64 \
    -kernel "$KERNEL_ELF" \
    -drive "file=$DISK_IMAGE,format=raw,if=ide,index=0,media=disk" \
    -serial "file:$serial_log" \
    -display none \
    -no-reboot \
    -no-shutdown \
    > "$qemu_log" 2>&1 &
  local qemu_pid=$!

  wait_for_marker "$qemu_pid" "$serial_log" "$qemu_log" "$marker" 240
  wait_for_marker "$qemu_pid" "$serial_log" "$qemu_log" "PERSIST_SAVE_OK" 240
  fail_if_bad_marker "$serial_log" "$qemu_log"

  if kill -0 "$qemu_pid" >/dev/null 2>&1; then
    kill "$qemu_pid" >/dev/null 2>&1 || true
    wait "$qemu_pid" >/dev/null 2>&1 || true
  fi
}

run_pass "$PASS1_LOG" "$PASS1_QEMU_LOG" "PERSIST_SAVE_EMPTY_OR_INVALID"
run_pass "$PASS2_LOG" "$PASS2_QEMU_LOG" "PERSIST_SAVE_PERSISTED_ACROSS_BOOT_OK"

{
  printf "PERSIST_SAVE_PASS1_LOG=artifacts/logs/persistent-save_pass1.log\n"
  cat "$PASS1_LOG"
  printf "PERSIST_SAVE_PASS2_LOG=artifacts/logs/persistent-save_pass2.log\n"
  cat "$PASS2_LOG"
} > "$LOG_FILE"

python3 - "$LOG_FILE" "$DISK_IMAGE" <<'PY'
import pathlib
import sys

log = pathlib.Path(sys.argv[1]).read_text(errors="ignore")
disk = pathlib.Path(sys.argv[2]).read_bytes()

required = [
    "PERSIST_SAVE_EMPTY_OR_INVALID",
    "PERSIST_SAVE_READBACK_OK",
    "PERSIST_SAVE_PREVIOUS_GENERATION=0x00000001",
    "PERSIST_SAVE_GENERATION=0x00000002",
    "PERSIST_SAVE_PERSISTED_ACROSS_BOOT_OK",
    "PERSIST_SAVE_OK",
]
missing = [marker for marker in required if marker not in log]
if missing:
    raise SystemExit(f"missing persistent-save markers: {missing!r}")

sector = disk[512:1024]
if sector[:8] != b"HOSDPSV1":
    raise SystemExit("persistent sector magic missing")
generation = int.from_bytes(sector[8:12], "little")
if generation != 2:
    raise SystemExit(f"unexpected persistent generation: {generation}")

hash_value = 2166136261
for byte in sector[:12]:
    hash_value ^= byte
    hash_value = (hash_value * 16777619) & 0xFFFFFFFF
expected = int.from_bytes(sector[12:16], "little")
if expected != hash_value:
    raise SystemExit("persistent sector checksum mismatch")
PY

echo "PERSIST_SAVE_OK"
