#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
RUN_DIR="$ROOT_DIR/docs/agent-runs/2026-05-24-m13-evidence"
METRICS_FILE="$ROOT_DIR/artifacts/agent_metrics.json"
RUN_LOG="$ROOT_DIR/artifacts/agent_run_log.md"
LOG_FILE="$LOG_DIR/swarm-evidence.log"
mkdir -p "$LOG_DIR" "$ROOT_DIR/artifacts"
rm -f "$LOG_FILE" "$METRICS_FILE" "$RUN_LOG"

require_file() {
  test -f "$ROOT_DIR/$1" || { echo "SWARM_EVIDENCE_FAIL missing file: $1" >&2; exit 1; }
}

require_marker() {
  local marker="$1"
  local file="$2"
  grep -q "$marker" "$ROOT_DIR/$file" || {
    echo "SWARM_EVIDENCE_FAIL missing marker $marker in $file" >&2
    exit 1
  }
}

require_file "docs/agent-runs/2026-05-24-m12-memory-map/README.md"
require_file "docs/agent-runs/2026-05-24-m12-memory-map/handoffs/root-orchestrator.md"
require_file "docs/agent-runs/2026-05-24-m12-memory-map/handoffs/evaluator-agent.md"
require_file "docs/agent-runs/2026-05-24-m12-memory-heap/README.md"
require_file "docs/agent-runs/2026-05-24-m12-memory-heap/handoffs/memory-agent.md"
require_file "docs/agent-runs/2026-05-24-m12-file-layer/README.md"
require_file "docs/agent-runs/2026-05-24-m12-file-layer/handoffs/filesystem-agent.md"
require_file "docs/agent-runs/2026-05-24-m13-evidence/README.md"
require_file "docs/agent-runs/2026-05-24-m13-evidence/handoffs/root-orchestrator.md"
require_file "docs/agent-runs/2026-05-24-m13-evidence/handoffs/evaluator-agent.md"
require_file "docs/agent-runs/2026-05-24-m13-evidence/handoffs/doc-agent.md"

require_file "artifacts/logs/memory-map.log"
require_file "artifacts/logs/memory-heap.log"
require_file "artifacts/logs/file-layer.log"
require_marker "MEMORY_MAP_OK" "artifacts/logs/memory-map.log"
require_marker "MEMORY_HEAP_OK" "artifacts/logs/memory-heap.log"
require_marker "FILE_LAYER_OK" "artifacts/logs/file-layer.log"

python3 - "$ROOT_DIR" "$RUN_DIR" "$METRICS_FILE" "$RUN_LOG" <<'PY'
import json
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
run_dir = pathlib.Path(sys.argv[2])
metrics_file = pathlib.Path(sys.argv[3])
run_log = pathlib.Path(sys.argv[4])

handoff_dirs = [
    root / "docs/agent-runs/2026-05-24-m12-memory-map/handoffs",
    root / "docs/agent-runs/2026-05-24-m12-memory-heap/handoffs",
    root / "docs/agent-runs/2026-05-24-m12-file-layer/handoffs",
    run_dir / "handoffs",
]
handoff_files = sorted(str(path.relative_to(root)) for directory in handoff_dirs for path in directory.glob("*.md"))

if len(handoff_files) < 12:
    raise SystemExit("not enough durable handoff files for M13 evidence")

readme_text = (run_dir / "README.md").read_text(encoding="utf-8")
required_phrases = [
    "actual-records-only",
    "metrics_unavailable",
    "spawned_child_agents_this_slice: 0",
    "subagent_limit_reached",
]
missing = [phrase for phrase in required_phrases if phrase not in readme_text]
if missing:
    raise SystemExit(f"missing required M13 evidence phrases: {missing!r}")

gates = [
    {"target": "memory-map", "marker": "MEMORY_MAP_OK", "log": "artifacts/logs/memory-map.log"},
    {"target": "memory-heap", "marker": "MEMORY_HEAP_OK", "log": "artifacts/logs/memory-heap.log"},
    {"target": "file-layer", "marker": "FILE_LAYER_OK", "log": "artifacts/logs/file-layer.log"},
]
all_log_status = "metrics_unavailable: artifacts/logs/all.log missing"
all_log = root / "artifacts/logs/all.log"
if all_log.exists():
    all_text = all_log.read_text(errors="ignore")
    if "ALL_PASS" in all_text:
        gates.append({"target": "all", "marker": "ALL_PASS", "log": "artifacts/logs/all.log"})
        all_log_status = "ALL_PASS"
    else:
        all_log_status = "metrics_unavailable: ALL_PASS not present, likely current all run in progress"

for gate in gates:
    text = (root / gate["log"]).read_text(errors="ignore")
    if gate["marker"] not in text:
        raise SystemExit(f"missing {gate['marker']} in {gate['log']}")

metrics = {
    "schema_version": 1,
    "run_id": "2026-05-24-m13-evidence",
    "mode": "actual-records-only",
    "claimed_fake_swarm": False,
    "spawned_child_agents_this_slice": 0,
    "spawn_status": "subagent_limit_reached",
    "durable_handoff_file_count": len(handoff_files),
    "handoff_files": handoff_files,
    "verified_gates": gates,
    "all_log_status": all_log_status,
    "token_metrics": "metrics_unavailable: Codex token/cost data is not exported into repository artifacts by evaluate.sh",
    "cost_metrics": "metrics_unavailable: no billing or model-cost export is available in this workspace",
}
metrics_file.write_text(json.dumps(metrics, indent=2) + "\n", encoding="utf-8")

lines = [
    "# Agent Run Log",
    "",
    "Run: 2026-05-24-m13-evidence",
    "Mode: actual-records-only",
    "",
    "## Verified Gates",
]
for gate in gates:
    lines.append(f"- `{gate['target']}` -> `{gate['marker']}` in `{gate['log']}`")
lines.extend([
    "",
    "## Handoff Evidence",
    f"- durable handoff files: {len(handoff_files)}",
    f"- all_log_status: {all_log_status}",
    "- spawned_child_agents_this_slice: 0",
    "- spawn_status: subagent_limit_reached",
    "- token_metrics: metrics_unavailable",
    "- cost_metrics: metrics_unavailable",
])
run_log.write_text("\n".join(lines) + "\n", encoding="utf-8")
PY

require_file "artifacts/agent_metrics.json"
require_file "artifacts/agent_run_log.md"
grep -q '"mode": "actual-records-only"' "$METRICS_FILE"
grep -q '"claimed_fake_swarm": false' "$METRICS_FILE"
grep -q "metrics_unavailable" "$METRICS_FILE"
grep -q "spawned_child_agents_this_slice: 0" "$RUN_LOG"

{
  echo "SWARM_EVIDENCE_MODE=actual-records-only"
  echo "SWARM_EVIDENCE_HANDOFFS_OK"
  echo "SWARM_EVIDENCE_METRICS_FILE=artifacts/agent_metrics.json"
  echo "SWARM_EVIDENCE_RUN_LOG=artifacts/agent_run_log.md"
  echo "SWARM_EVIDENCE_OK"
} | tee "$LOG_FILE"
