#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
LOG_FILE="$LOG_DIR/real-agent-swarm-run.log"
RUN_REPORT="$ROOT_DIR/artifacts/real_agent_swarm_run.md"
METRICS="$ROOT_DIR/artifacts/real_agent_swarm_metrics.json"
mkdir -p "$LOG_DIR"
rm -f "$LOG_FILE"

test -s "$RUN_REPORT"
test -s "$METRICS"

python3 - "$RUN_REPORT" "$METRICS" <<'PY'
import json
import pathlib
import sys

report = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8")
metrics = json.loads(pathlib.Path(sys.argv[2]).read_text(encoding="utf-8"))

if metrics.get("schema_version") != 1:
    raise SystemExit("bad real-agent metrics schema")
if metrics.get("mode") != "codex-native-subagents":
    raise SystemExit("real-agent run did not use codex native subagents")
agents = metrics.get("agents", [])
if len(agents) < 3:
    raise SystemExit("real-agent run needs at least three agents")
if len({agent.get("agent_id") for agent in agents}) != len(agents):
    raise SystemExit("agent ids are missing or duplicated")
if any(agent.get("status") != "completed" for agent in agents):
    raise SystemExit("not all agents completed")
if not all(agent.get("task") and agent.get("summary") for agent in agents):
    raise SystemExit("agent task/summary evidence missing")
if metrics.get("fabricated_claims_allowed") is not False:
    raise SystemExit("fabricated claim guard missing")
if metrics.get("parallel_agent_count", 0) < 3:
    raise SystemExit("parallel agent count missing")
if "REAL_AGENT_SWARM_RUN" not in report:
    raise SystemExit("run report missing durable run marker")
PY

{
  echo "REAL_AGENT_SWARM_RUN_REPORT=artifacts/real_agent_swarm_run.md"
  echo "REAL_AGENT_SWARM_METRICS=artifacts/real_agent_swarm_metrics.json"
  echo "REAL_AGENT_SWARM_RUN_OK"
} | tee "$LOG_FILE"
