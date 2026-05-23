#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
LOG_FILE="$LOG_DIR/doom-init.log"
BUILD_DIR="$ROOT_DIR/build/doom_host"
mkdir -p "$LOG_DIR" "$BUILD_DIR"
rm -f "$LOG_FILE" "$BUILD_DIR/doom_host_smoke" "$BUILD_DIR/upstream_doomgeneric.o"

cd "$ROOT_DIR"

if find ports/doomgeneric -type f \( -iname '*.wad' -o -iname '*.iwad' -o -iname '*.lmp' \) | grep -q .; then
  echo "DOOM_ASSET_FAIL: commercial or binary Doom asset-like files must not be committed." | tee "$LOG_FILE" >&2
  exit 1
fi

required_sources=(
  ports/doomgeneric/doom_port.h
  ports/doomgeneric/doom_os_glue.c
  ports/doomgeneric/wad_loader.c
  ports/doomgeneric/doom_host_smoke.c
  ports/doomgeneric/upstream/LICENSE
  ports/doomgeneric/upstream/UPSTREAM_COMMIT
  ports/doomgeneric/upstream/doomgeneric/doomgeneric.c
  ports/doomgeneric/upstream/doomgeneric/doomgeneric.h
)

for path in "${required_sources[@]}"; do
  if [[ ! -f "$path" ]]; then
    echo "DOOM_INIT_FAIL: missing $path" | tee "$LOG_FILE" >&2
    exit 1
  fi
done

gcc -std=c99 -Wall -Wextra -Werror \
  -DDOOMGENERIC_RESX=320 \
  -DDOOMGENERIC_RESY=200 \
  -Iports/doomgeneric \
  -Iports/doomgeneric/upstream/doomgeneric \
  ports/doomgeneric/doom_os_glue.c \
  ports/doomgeneric/wad_loader.c \
  ports/doomgeneric/doom_host_smoke.c \
  -o "$BUILD_DIR/doom_host_smoke" \
  >> "$LOG_FILE" 2>&1

gcc -std=c99 -Wall -Wextra -Werror \
  -DDOOMGENERIC_RESX=320 \
  -DDOOMGENERIC_RESY=200 \
  -Iports/doomgeneric/upstream/doomgeneric \
  -c ports/doomgeneric/upstream/doomgeneric/doomgeneric.c \
  -o "$BUILD_DIR/upstream_doomgeneric.o" \
  >> "$LOG_FILE" 2>&1

"$BUILD_DIR/doom_host_smoke" >> "$LOG_FILE" 2>&1

if grep -q "DOOM_INIT_OK" "$LOG_FILE" && [[ -f "$BUILD_DIR/upstream_doomgeneric.o" ]]; then
  echo "DOOM_INIT_OK"
  exit 0
fi

echo "DOOM_INIT_FAIL: expected DOOM_INIT_OK in artifacts/logs/doom-init.log" >&2
exit 1
