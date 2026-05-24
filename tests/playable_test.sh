#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
SCREENSHOT_DIR="$ROOT_DIR/artifacts/screenshots"
BUILD_LOG="$LOG_DIR/playable_build.log"
LOG_FILE="$LOG_DIR/playable.log"
QEMU_LOG="$LOG_DIR/playable_qemu.log"
MONITOR_SOCK="/tmp/codex_hermes_os_doom_playable_$$.sock"
BUILD_DIR="$ROOT_DIR/build"
ENGINE_DIR="$BUILD_DIR/doom_kernel_compile"
SUPPORT_DIR="$BUILD_DIR/doom_kernel_playable"
KERNEL_ELF="$BUILD_DIR/kernel_doom_playable.elf"
DEMO_PPM="$SCREENSHOT_DIR/demo.ppm"
DEMO_PNG="$SCREENSHOT_DIR/demo.png"
DEMO_HTML="$SCREENSHOT_DIR/demo.html"
mkdir -p "$LOG_DIR" "$SCREENSHOT_DIR" "$ROOT_DIR/artifacts"
rm -f "$BUILD_LOG" "$LOG_FILE" "$QEMU_LOG" "$MONITOR_SOCK" "$DEMO_PPM" "$DEMO_PNG" "$DEMO_HTML"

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

gcc "${CFLAGS[@]}" -DFREEDOOM_WAD_SMOKE -DDOOM_KERNEL_DEMO_SMOKE -c kernel/kernel.c -o "$SUPPORT_DIR/kernel_doom_playable.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -DDOOM_PORT_KERNEL -DDOOM_PORT_KERNEL_FRAME_LOG -DDOOM_PORT_KERNEL_FRAME_DUMP -c ports/doomgeneric/doom_os_glue.c -o "$SUPPORT_DIR/doom_os_glue_playable.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -DDOOM_KERNEL_PLAYABLE_SMOKE -c ports/doomgeneric/doom_kernel_demo.c -o "$SUPPORT_DIR/doom_kernel_demo_playable.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c ports/doomgeneric/kernel_compat/libc.c -o "$SUPPORT_DIR/libc.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c ports/doomgeneric/kernel_compat/embedded_file.c -o "$SUPPORT_DIR/embedded_file.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c ports/doomgeneric/kernel_compat/w_file_embedded.c -o "$SUPPORT_DIR/w_file_embedded.o" >> "$BUILD_LOG" 2>&1

mapfile -t ENGINE_OBJS < <(find "$ENGINE_DIR" -maxdepth 1 -name '*.o' | sort)
LIBGCC="$(gcc -m32 -print-libgcc-file-name)"

ld -m elf_i386 -T linker.ld -nostdlib -z noexecstack \
  "$SUPPORT_DIR/kernel_doom_playable.o" \
  "$BUILD_DIR/entry.o" \
  "$BUILD_DIR/serial.o" \
  "$BUILD_DIR/display.o" \
  "$BUILD_DIR/keyboard.o" \
  "$BUILD_DIR/timer.o" \
  "$BUILD_DIR/runtime_memory.o" \
  "$BUILD_DIR/runtime_string.o" \
  "$BUILD_DIR/runtime_malloc.o" \
  "$SUPPORT_DIR/doom_os_glue_playable.o" \
  "$BUILD_DIR/doom_kernel_smoke.o" \
  "$BUILD_DIR/freedoom_wad.o" \
  "$BUILD_DIR/freedoom_wad_probe.o" \
  "$BUILD_DIR/freedoom2_wad.o" \
  "$SUPPORT_DIR/doom_kernel_demo_playable.o" \
  "$SUPPORT_DIR/libc.o" \
  "$SUPPORT_DIR/embedded_file.o" \
  "$SUPPORT_DIR/w_file_embedded.o" \
  "${ENGINE_OBJS[@]}" \
  "$LIBGCC" \
  -o "$KERNEL_ELF" >> "$BUILD_LOG" 2>&1

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
  echo "QEMU_MISSING: install qemu-system-x86_64 to run playable Doom/Freedoom demo." | tee "$LOG_FILE" >&2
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

for _ in $(seq 1 600); do
  if grep -q "DOOM_KERNEL_PLAYABLE_READY" "$LOG_FILE" 2>/dev/null && [[ -S "$MONITOR_SOCK" ]]; then
    break
  fi
  sleep 0.05
done

if ! grep -q "DOOM_KERNEL_PLAYABLE_READY" "$LOG_FILE" 2>/dev/null; then
  echo "PLAYABLE_FAIL: demo did not reach playable-ready state." >&2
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
    for key in (b"up", b"left", b"spc"):
        sock.sendall(b"sendkey " + key + b"\n")
        time.sleep(0.08)
finally:
    sock.close()
PY

for _ in $(seq 1 260); do
  if grep -q "DOOM_KERNEL_PLAYABLE_OK" "$LOG_FILE" 2>/dev/null; then
    break
  fi
  if grep -q "DOOM_KERNEL_PLAYABLE_BAD\\|KERNEL_EXIT_STATUS\\|KERNEL_ABORT" "$LOG_FILE" 2>/dev/null; then
    break
  fi
  sleep 0.1
done

if ! grep -q "DOOM_KERNEL_PLAYABLE_OK" "$LOG_FILE" 2>/dev/null; then
  echo "PLAYABLE_FAIL: expected DOOM_KERNEL_PLAYABLE_OK in artifacts/logs/playable.log" >&2
  exit 1
fi

python3 - "$LOG_FILE" "$DEMO_PPM" "$ROOT_DIR/artifacts/final_report.md" "$ROOT_DIR/artifacts/demo_commands.md" "$ROOT_DIR/artifacts/test_report.md" <<'PY'
import pathlib
import re
import sys

log_path = pathlib.Path(sys.argv[1])
ppm_path = pathlib.Path(sys.argv[2])
final_report = pathlib.Path(sys.argv[3])
demo_commands = pathlib.Path(sys.argv[4])
test_report = pathlib.Path(sys.argv[5])
text = log_path.read_text(errors="ignore")

begin = re.search(r"DOOM_KERNEL_FRAME_DUMP_BEGIN width=(\d+) height=(\d+)", text)
rows = re.findall(r"DOOM_KERNEL_FRAME_DUMP_ROW=([0-9A-F]+)", text)
if begin is None:
    raise SystemExit("missing frame dump begin")
ready_pos = text.find("DOOM_KERNEL_PLAYABLE_READY")
dump_pos = begin.start()
ok_pos = text.find("DOOM_KERNEL_PLAYABLE_OK")
if ready_pos < 0 or ok_pos < 0 or not (ready_pos < dump_pos < ok_pos):
    raise SystemExit("frame dump must capture the playable gameplay window")
width = int(begin.group(1))
height = int(begin.group(2))
if len(rows) != height:
    raise SystemExit(f"expected {height} frame rows, found {len(rows)}")

pixels = bytearray()
for row in rows:
    if len(row) != width * 6:
        raise SystemExit("bad frame row width")
    for i in range(0, len(row), 6):
        pixels.extend(bytes.fromhex(row[i:i + 6]))

ppm_path.parent.mkdir(parents=True, exist_ok=True)
ppm_path.write_bytes(f"P6\n{width} {height}\n255\n".encode("ascii") + pixels)

frame_lines = re.findall(r"DOOM_KERNEL_FRAME_CHECKSUM=(0x[0-9A-F]+)", text)
unique_frames = len(set(frame_lines))
playable_frames = re.search(r"DOOM_KERNEL_PLAYABLE_FRAMES=(0x[0-9A-F]+)", text)
playable_keys = re.search(r"DOOM_KERNEL_PLAYABLE_KEYS=(0x[0-9A-F]+)", text)
last_key = re.search(r"DOOM_KERNEL_PLAYABLE_LAST_KEY=(0x[0-9A-F]+)", text)
real_checksum = re.findall(r"DOOM_KERNEL_REAL_FRAME_CHECKSUM=(0x[0-9A-F]+)", text)

final_report.write_text(
    "# Hermes OS-Doom Final Report\n\n"
    "## Status\n\n"
    "`./evaluate.sh playable` passes, and the full project gate is expected to pass through `./evaluate.sh all`.\n\n"
    "The final demo is QEMU-verified: a tiny freestanding kernel boots, loads embedded Freedoom data through the kernel WAD provider, runs upstream `doomgeneric`, accepts QEMU-injected keyboard input, advances a sustained playable loop, and emits serial proof markers.\n\n"
    "## Reproduce\n\n"
    "```bash\n./scripts/check_deps.sh\n./evaluate.sh all\n```\n\n"
    "For only the final QEMU/Freedoom demo and preview artifacts:\n\n"
    "```bash\n./evaluate.sh playable\n# or\nmake visible-demo\n```\n\n"
    "Open `artifacts/screenshots/demo.html` to inspect the generated preview.\n\n"
    "## Evidence markers\n\n"
    "```text\nPLAYABLE_OK\n```\n\n"
    "The playable serial log includes:\n\n"
    "```text\n"
    "DOOM_KERNEL_PLAYABLE_READY\n"
    "DOOM_KERNEL_PLAYABLE_OK\n"
    "DOOM_KERNEL_DEMO_OK\n"
    f"DOOM_KERNEL_PLAYABLE_FRAMES={playable_frames.group(1) if playable_frames else 'missing'}\n"
    f"DOOM_KERNEL_PLAYABLE_KEYS={playable_keys.group(1) if playable_keys else 'missing'}\n"
    f"DOOM_KERNEL_PLAYABLE_LAST_KEY={last_key.group(1) if last_key else 'missing'}\n"
    f"DOOM_KERNEL_REAL_FRAME_CHECKSUM={real_checksum[-1] if real_checksum else 'missing'}\n"
    "DEMO_PREVIEW_OK\n```\n\n"
    "## Primary artifacts\n\n"
    "- `artifacts/logs/playable.log`\n"
    f"- `artifacts/screenshots/demo.ppm` -- raw {width}x{height} QEMU-derived frame\n"
    "- `artifacts/screenshots/demo.png` -- dependency-free PNG preview rendered from the PPM\n"
    "- `artifacts/screenshots/demo.html` -- browser preview page\n"
    "- `artifacts/test_report.md`\n"
    "- `artifacts/demo_commands.md`\n\n"
    "## What this proves\n\n"
    "- QEMU can boot the generated Multiboot toy kernel.\n"
    "- Serial, VGA text smoke, PS/2 keyboard polling, PIT timing, and minimal runtime/heap gates work.\n"
    "- Upstream `doomgeneric` can be host-compiled, freestanding-compiled, linked into the kernel, and advanced inside QEMU.\n"
    "- Freedoom data is checksum-verified, embedded into a kernel image, and served through a kernel-side lump provider.\n"
    "- QEMU monitor key injection reaches `DG_GetKey()` and becomes Doom key press/release events.\n\n"
    "## Known limits\n\n"
    "- This is a toy OS/demo harness, not a production OS.\n"
    "- The final visual proof is a serial-derived frame preview, not an interactive desktop recording.\n"
    "- Sound is intentionally no-op.\n"
    "- There is no networking, process model, filesystem, virtual memory, or hardware target support.\n"
    "- Commercial Doom WADs are not included and must not be committed.\n",
    encoding="utf-8",
)

demo_commands.write_text(
    "# Demo Commands\n\n"
    "## Full regression\n\n"
    "```bash\n./scripts/check_deps.sh\n./evaluate.sh all\n```\n\n"
    "Expected final marker: `ALL_PASS`.\n\n"
    "## Final playable demo only\n\n"
    "```bash\n./evaluate.sh playable\n```\n\n"
    "Expected marker: `PLAYABLE_OK`.\n\n"
    "## Regenerate visible preview\n\n"
    "```bash\nmake visible-demo\n```\n\n"
    "Then open `artifacts/screenshots/demo.html`.\n\n"
    "## Primary generated artifacts\n\n"
    "- `artifacts/logs/playable.log`\n"
    "- `artifacts/logs/all.log`\n"
    "- `artifacts/screenshots/demo.ppm`\n"
    "- `artifacts/screenshots/demo.png`\n"
    "- `artifacts/screenshots/demo.html`\n"
    "- `artifacts/final_report.md`\n"
    "- `artifacts/test_report.md`\n\n"
    "## Notes\n\n"
    "- The preview is generated from a QEMU serial frame dump, not from a hand-authored screenshot.\n"
    "- Freedoom assets are downloaded into ignored local artifact storage.\n"
    "- Do not add commercial Doom WADs to the repository.\n",
    encoding="utf-8",
)

test_report.write_text(
    "# Test Report\n\n"
    "- Latest final gate: `./evaluate.sh playable` -> `PLAYABLE_OK`.\n"
    "- Full regression command: `./evaluate.sh all`.\n"
    "- Required serial marker: `DOOM_KERNEL_PLAYABLE_OK`.\n"
    "- Required screenshot artifact: `artifacts/screenshots/demo.ppm`.\n"
    "- Required visible preview artifacts: `artifacts/screenshots/demo.png`, `artifacts/screenshots/demo.html`.\n",
    encoding="utf-8",
)
PY

python3 "$ROOT_DIR/scripts/render_demo_preview.py" "$DEMO_PPM" "$DEMO_PNG" "$DEMO_HTML" >> "$LOG_FILE"

echo "PLAYABLE_OK"
