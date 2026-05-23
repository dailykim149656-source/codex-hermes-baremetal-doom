#!/usr/bin/env bash
set -euo pipefail

TARGET="${1:-all}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
mkdir -p "$LOG_DIR"

not_implemented() {
  local target="$1"
  echo "${target^^}_NOT_IMPLEMENTED: scaffold exists, implementation target is pending." | tee "$LOG_DIR/${target}.log" >&2
  exit 3
}

require_file() {
  test -f "$ROOT_DIR/$1" || { echo "Missing required file: $1" >&2; exit 1; }
}

require_dir() {
  test -d "$ROOT_DIR/$1" || { echo "Missing required directory: $1" >&2; exit 1; }
}

case "$TARGET" in
  sanity)
    require_file "PRD.md"
    require_file "README.md"
    require_file "architecture.md"
    require_file "progress.md"
    require_file "failure_log.md"
    require_file "Makefile"
    require_file "evaluate.sh"
    require_dir "contracts"
    require_dir "kernel"
    require_dir "drivers"
    require_dir "runtime"
    require_dir "ports/doomgeneric"
    require_dir "tests"
    require_dir "artifacts/logs"
    for contract in boot display input timer memory doom evaluator; do
      require_file "contracts/${contract}.md"
    done
    echo "SANITY_OK"
    ;;
  build)
    make clean
    make build
    ;;
  boot|display|input|timer|runtime|doom-init|doom-frame)
    not_implemented "$TARGET"
    ;;
  all)
    "$0" sanity
    "$0" build
    "$0" boot
    "$0" display
    "$0" input
    "$0" timer
    "$0" runtime
    "$0" doom-init
    "$0" doom-frame
    echo "ALL_PASS"
    ;;
  *)
    echo "Unknown target: $TARGET" >&2
    echo "Usage: $0 {sanity|build|boot|display|input|timer|runtime|doom-init|doom-frame|all}" >&2
    exit 2
    ;;
esac
