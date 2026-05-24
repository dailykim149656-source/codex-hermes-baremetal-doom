#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPORT="$ROOT_DIR/artifacts/public_demo_report.md"

cd "$ROOT_DIR"
mkdir -p artifacts/logs artifacts/screenshots

echo "PUBLIC_DEMO_START"
./evaluate.sh playable
echo "PUBLIC_DEMO_PLAYABLE_OK"
./evaluate.sh live-display
echo "PUBLIC_DEMO_LIVE_DISPLAY_OK"

python3 - "$ROOT_DIR" "$REPORT" <<'PY'
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
report = pathlib.Path(sys.argv[2])

required = [
    ("artifacts/logs/playable.log", "DOOM_KERNEL_PLAYABLE_OK"),
    ("artifacts/logs/live-display.log", "LIVE_DISPLAY_OK"),
    ("artifacts/screenshots/demo.ppm", None),
    ("artifacts/screenshots/demo.png", None),
    ("artifacts/screenshots/demo.html", None),
    ("artifacts/screenshots/live-display.ppm", None),
    ("artifacts/screenshots/live-display.png", None),
    ("artifacts/screenshots/live-display.html", None),
    ("artifacts/final_report.md", None),
    ("artifacts/test_report.md", None),
    ("artifacts/demo_commands.md", None),
]

for rel, marker in required:
    path = root / rel
    if not path.is_file() or path.stat().st_size == 0:
        raise SystemExit(f"missing or empty public demo artifact: {rel}")
    if marker is not None and marker not in path.read_text(errors="ignore"):
        raise SystemExit(f"missing {marker} in {rel}")

report.write_text(
    "# Public Demo Report\n\n"
    "Status: PUBLIC_DEMO_OK\n\n"
    "This package is a conservative, reproducible QEMU/Freedoom demo for the "
    "Hermes OS-Doom harness. It proves that the toy Multiboot kernel can boot "
    "in QEMU, run the existing playable Doom/Freedoom smoke, capture a visible "
    "demo preview, and capture the live-display VNC/screendump surface artifacts.\n\n"
    "## One-command Reproduction\n\n"
    "```bash\n"
    "./scripts/run_public_demo.sh\n"
    "```\n\n"
    "## Generated Artifacts\n\n"
    "- `artifacts/logs/playable.log`\n"
    "- `artifacts/logs/live-display.log`\n"
    "- `artifacts/screenshots/demo.ppm`\n"
    "- `artifacts/screenshots/demo.png`\n"
    "- `artifacts/screenshots/demo.html`\n"
    "- `artifacts/screenshots/live-display.ppm`\n"
    "- `artifacts/screenshots/live-display.png`\n"
    "- `artifacts/screenshots/live-display.html`\n"
    "- `artifacts/videos/live-display-frames/live-display-*.ppm`\n"
    "- `artifacts/final_report.md`\n"
    "- `artifacts/test_report.md`\n"
    "- `artifacts/demo_commands.md`\n\n"
    "## Claim Boundary\n\n"
    "This is a toy OS/demo harness with evaluator-backed QEMU gates. It does not "
    "claim Google-demo parity, production OS status, persistent storage, sound, "
    "networking, or commercial Doom asset inclusion.\n",
    encoding="utf-8",
)
PY

echo "PUBLIC_DEMO_REPORT=artifacts/public_demo_report.md"
echo "PUBLIC_DEMO_OK"
