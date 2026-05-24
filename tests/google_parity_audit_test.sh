#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
LOG_FILE="$LOG_DIR/google-parity-audit.log"
REPORT="$ROOT_DIR/artifacts/google_parity_report.md"
SCORE="$ROOT_DIR/artifacts/google_parity_score.json"
mkdir -p "$LOG_DIR" "$ROOT_DIR/artifacts"
rm -f "$LOG_FILE" "$REPORT" "$SCORE"

cd "$ROOT_DIR"
python3 "$ROOT_DIR/scripts/generate_google_parity_report.py" "$ROOT_DIR"

test -s "$REPORT"
test -s "$SCORE"
grep -q "parity_achieved:" "$REPORT"
grep -q "Not allowed:" "$REPORT"

python3 - "$SCORE" <<'PY'
import json
import pathlib
import sys

score = json.loads(pathlib.Path(sys.argv[1]).read_text())
if score["score"] <= 0 or score["max_score"] != 100:
    raise SystemExit("bad parity score shape")
if "parity_achieved" not in score:
    raise SystemExit("missing parity_achieved")
if score["parity_achieved"]:
    if score["score"] < 90:
        raise SystemExit("parity achieved with score below threshold")
    required = [
        "all_pass",
        "playable",
        "live_display",
        "public_demo",
        "swarm_evidence",
        "paging",
        "physical_allocator",
        "persistent_save",
        "video_capture",
        "real_agent_swarm_run",
    ]
    missing = [key for key in required if not score["checks"].get(key)]
    if missing:
        raise SystemExit(f"parity achieved with missing checks: {missing!r}")
else:
    if not score["next_gates"]:
        raise SystemExit("missing next gates before parity is achieved")
PY

{
  echo "GOOGLE_PARITY_AUDIT_REPORT=artifacts/google_parity_report.md"
  echo "GOOGLE_PARITY_AUDIT_SCORE=artifacts/google_parity_score.json"
  echo "GOOGLE_PARITY_AUDIT_OK"
} | tee "$LOG_FILE"
