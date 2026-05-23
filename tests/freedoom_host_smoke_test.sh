#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
LOG_FILE="$LOG_DIR/freedoom-host.log"
BUILD_DIR="$ROOT_DIR/build/doom_host"
BIN="$BUILD_DIR/freedoom_host_smoke"
mkdir -p "$LOG_DIR" "$BUILD_DIR"
rm -f "$LOG_FILE" "$BIN"

cd "$ROOT_DIR"

if find . -path './.git' -prune -o -type f \( -iname 'doom.wad' -o -iname 'doom2.wad' -o -iname 'plutonia.wad' -o -iname 'tnt.wad' \) -print | grep -q .; then
  echo "FREEDOOM_ASSET_FAIL: commercial Doom IWAD files must not be present." | tee "$LOG_FILE" >&2
  exit 1
fi

WAD_FILE="$("$ROOT_DIR/scripts/fetch_freedoom.sh" | tail -1)"

python3 - "$ROOT_DIR" "$BIN" <<'PY' >> "$LOG_FILE" 2>&1
import pathlib
import shlex
import subprocess
import sys

root = pathlib.Path(sys.argv[1])
bin_path = pathlib.Path(sys.argv[2])
upstream = root / "ports" / "doomgeneric" / "upstream" / "doomgeneric"
makefile = upstream / "Makefile"

src_line = ""
for line in makefile.read_text().splitlines():
    if line.startswith("SRC_DOOM ="):
        src_line = line.split("=", 1)[1].strip()
        break
if not src_line:
    raise SystemExit("SRC_DOOM not found in upstream Makefile")

sources = []
for obj in src_line.split():
    if not obj.endswith(".o"):
        continue
    source = obj[:-2] + ".c"
    if source == "doomgeneric_xlib.c":
        continue
    sources.append(str(upstream / source))

cmd = [
    "gcc",
    "-std=c99",
    "-Wall",
    "-Wextra",
    "-DNORMALUNIX",
    "-DLINUX",
    "-D_DEFAULT_SOURCE",
    "-DDOOM_PORT_HOST_EXIT_AFTER_FRAME",
    "-DDOOMGENERIC_RESX=320",
    "-DDOOMGENERIC_RESY=200",
    f"-I{root / 'ports' / 'doomgeneric'}",
    f"-I{upstream}",
    *sources,
    str(root / "ports" / "doomgeneric" / "doom_os_glue.c"),
    str(root / "ports" / "doomgeneric" / "doom_freedoom_smoke.c"),
    "-lm",
    "-o",
    str(bin_path),
]
print(" ".join(shlex.quote(part) for part in cmd))
subprocess.run(cmd, check=True)
PY

set +e
(
  cd "$BUILD_DIR"
  timeout 20s "$BIN" \
    -iwad "$WAD_FILE" \
    -nosound \
    -nomusic \
    -nomonsters \
    -warp 1 1
) >> "$LOG_FILE" 2>&1
status=$?
set -e

if [[ "$status" -ne 0 ]]; then
  echo "FREEDOOM_HOST_FAIL: host smoke exited with status $status" >&2
  exit 1
fi

if grep -q "FREEDOOM_HOST_FRAME_OK" "$LOG_FILE"; then
  echo "FREEDOOM_HOST_OK"
  exit 0
fi

echo "FREEDOOM_HOST_FAIL: expected FREEDOOM_HOST_FRAME_OK in artifacts/logs/freedoom-host.log" >&2
exit 1
