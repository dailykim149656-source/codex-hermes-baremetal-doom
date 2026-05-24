#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
LOG_FILE="$LOG_DIR/doom-kernel-compile.log"
BUILD_DIR="$ROOT_DIR/build/doom_kernel_compile"
mkdir -p "$LOG_DIR"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"
rm -f "$LOG_FILE"

cd "$ROOT_DIR"

python3 - "$ROOT_DIR" "$BUILD_DIR" "$LOG_FILE" <<'PY'
import pathlib
import shlex
import subprocess
import sys

root = pathlib.Path(sys.argv[1])
build_dir = pathlib.Path(sys.argv[2])
log_file = pathlib.Path(sys.argv[3])
upstream = root / "ports" / "doomgeneric" / "upstream" / "doomgeneric"
makefile = upstream / "Makefile"

src_line = ""
for line in makefile.read_text().splitlines():
    if line.startswith("SRC_DOOM ="):
        src_line = line.split("=", 1)[1].strip()
        break

if not src_line:
    raise SystemExit("DOOM_KERNEL_COMPILE_FAIL: SRC_DOOM not found in upstream Makefile")

skip_sources = {
    "doomgeneric_xlib.c",
    "w_file_stdc.c",
}

sources = []
for obj in src_line.split():
    if not obj.endswith(".o"):
        continue
    source = obj[:-2] + ".c"
    if source in skip_sources:
        continue
    sources.append(upstream / source)

common = [
    "gcc",
    "-m32",
    "-ffreestanding",
    "-fno-pie",
    "-fno-stack-protector",
    "-fno-builtin",
    "-fno-asynchronous-unwind-tables",
    "-std=c99",
    "-Wall",
    "-Wextra",
    "-DDOOMGENERIC_RESX=320",
    "-DDOOMGENERIC_RESY=200",
    "-DNORMALUNIX",
    "-DLINUX",
    "-DDOOM_PORT_KERNEL",
    "-Iports/doomgeneric/kernel_compat/include",
    "-Ikernel",
    "-Idrivers",
    "-Iruntime",
    "-Iports/doomgeneric",
    f"-I{upstream}",
]

ok_count = 0
failed_sources = []

with log_file.open("w") as log:
    log.write("DOOM_KERNEL_COMPILE_BEGIN\n")
    log.write("SKIPPED_SOURCES=" + ",".join(sorted(skip_sources)) + "\n")

    for source in sources:
        obj = build_dir / f"{source.stem}.o"
        obj.parent.mkdir(parents=True, exist_ok=True)
        cmd = common + ["-c", str(source), "-o", str(obj)]
        log.write("COMPILE " + shlex.join(cmd) + "\n")
        proc = subprocess.run(cmd, stdout=log, stderr=log)
        if proc.returncode == 0:
            ok_count += 1
        else:
            failed_sources.append(source.name)
            log.write(f"FAILED {source.name} status={proc.returncode}\n")

    log.write(f"COMPILE_SUMMARY ok={ok_count} failed={len(failed_sources)}\n")
    if failed_sources:
        log.write("FAILED_SOURCES=" + ",".join(failed_sources) + "\n")
    else:
        log.write("DOOM_KERNEL_COMPILE_OK\n")

if failed_sources:
    print("DOOM_KERNEL_COMPILE_FAIL: see artifacts/logs/doom-kernel-compile.log", file=sys.stderr)
    raise SystemExit(1)

print("DOOM_KERNEL_COMPILE_OK")
PY
