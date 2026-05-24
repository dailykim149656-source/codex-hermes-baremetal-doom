#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
LOG_FILE="$LOG_DIR/public-demo.log"
mkdir -p "$LOG_DIR"
rm -f "$LOG_FILE"

cd "$ROOT_DIR"
"$ROOT_DIR/scripts/run_public_demo.sh" > "$LOG_FILE" 2>&1

grep -q "PUBLIC_DEMO_PLAYABLE_OK" "$LOG_FILE"
grep -q "PUBLIC_DEMO_LIVE_DISPLAY_OK" "$LOG_FILE"
grep -q "PUBLIC_DEMO_REPORT=artifacts/public_demo_report.md" "$LOG_FILE"
grep -q "PUBLIC_DEMO_OK" "$LOG_FILE"
grep -q "Google-demo parity" "$ROOT_DIR/artifacts/public_demo_report.md"
grep -q "does not claim Google-demo parity" "$ROOT_DIR/artifacts/public_demo_report.md"

echo "PUBLIC_DEMO_OK"
