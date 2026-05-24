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

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || { echo "Missing required command: $1" >&2; exit 1; }
}

run_boot() {
  require_file "build/kernel.elf"
  if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
    echo "QEMU_MISSING: install qemu-system-x86_64 to run ./evaluate.sh boot." | tee "$LOG_DIR/boot.log" >&2
    exit 4
  fi

  set +e
  timeout 10s qemu-system-x86_64 \
    -kernel "$ROOT_DIR/build/kernel.elf" \
    -serial stdio \
    -display none \
    -no-reboot \
    -no-shutdown \
    > "$LOG_DIR/boot.log" 2>&1
  local qemu_status=$?
  set -e

  if grep -q "KERNEL_START" "$LOG_DIR/boot.log" && grep -q "BOOT_OK" "$LOG_DIR/boot.log"; then
    echo "BOOT_OK"
    exit 0
  fi

  echo "BOOT_FAIL: expected KERNEL_START and BOOT_OK in artifacts/logs/boot.log; qemu_status=${qemu_status}" >&2
  exit 1
}

run_display() {
  "$ROOT_DIR/tests/display_test.sh"
}

run_input() {
  "$ROOT_DIR/tests/input_test.sh"
}

run_timer() {
  "$ROOT_DIR/tests/timer_test.sh"
}

run_runtime() {
  "$ROOT_DIR/tests/runtime_test.sh"
}

run_memory_map() {
  "$ROOT_DIR/tests/memory_map_test.sh"
}

run_memory_heap() {
  "$ROOT_DIR/tests/memory_heap_test.sh"
}

run_paging() {
  "$ROOT_DIR/tests/paging_test.sh"
}

run_physical_allocator() {
  "$ROOT_DIR/tests/physical_allocator_test.sh"
}

run_persistent_save() {
  "$ROOT_DIR/tests/persistent_save_test.sh"
}

run_file_layer() {
  "$ROOT_DIR/tests/file_layer_test.sh"
}

run_swarm_evidence() {
  "$ROOT_DIR/tests/swarm_evidence_test.sh"
}

run_public_demo() {
  "$ROOT_DIR/tests/public_demo_test.sh"
}

run_video_capture_demo() {
  "$ROOT_DIR/tests/video_capture_demo_test.sh"
}

run_real_agent_swarm_run() {
  "$ROOT_DIR/tests/real_agent_swarm_run_test.sh"
}

run_google_parity_audit() {
  "$ROOT_DIR/tests/google_parity_audit_test.sh"
}

run_doom_init() {
  "$ROOT_DIR/tests/doom_host_compile_test.sh"
}

run_doom_frame() {
  "$ROOT_DIR/tests/doom_frame_test.sh"
}

run_doom_os_bridge() {
  "$ROOT_DIR/tests/doom_os_bridge_test.sh"
}

run_freedoom_host() {
  "$ROOT_DIR/tests/freedoom_host_smoke_test.sh"
}

run_freedoom_qemu() {
  "$ROOT_DIR/tests/freedoom_qemu_wad_test.sh"
}

run_doom_kernel_compile() {
  "$ROOT_DIR/tests/doom_kernel_compile_test.sh"
}

run_doom_kernel_link() {
  "$ROOT_DIR/tests/doom_kernel_link_test.sh"
}

run_doom_kernel_demo() {
  "$ROOT_DIR/tests/doom_kernel_demo_test.sh"
}

run_doom_kernel_input() {
  "$ROOT_DIR/tests/doom_kernel_input_test.sh"
}

run_hardening() {
  "$ROOT_DIR/tests/hardening_test.sh"
}

run_assert_panic() {
  "$ROOT_DIR/tests/assert_panic_test.sh"
}

run_live_display() {
  "$ROOT_DIR/tests/live_display_test.sh"
}

run_interactive_input() {
  "$ROOT_DIR/tests/interactive_input_test.sh"
}

run_irq() {
  "$ROOT_DIR/tests/irq_test.sh"
}

run_irq_doom() {
  "$ROOT_DIR/tests/irq_doom_test.sh"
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
    for contract in boot display input timer memory paging physical-allocator persistent-save file-layer agent-evidence public-demo video-capture-demo real-agent-swarm-run google-parity doom evaluator interrupts; do
      require_file "contracts/${contract}.md"
    done
    echo "SANITY_OK"
    ;;
  deps)
    "$ROOT_DIR/scripts/check_deps.sh"
    ;;
  build)
    make clean
    make build | tee "$LOG_DIR/build.log"
    require_file "build/kernel.elf"
    require_file "build/kernel.bin"
    ;;
  boot)
    run_boot
    ;;
  display)
    run_display
    ;;
  input)
    run_input
    ;;
  timer)
    run_timer
    ;;
  runtime)
    run_runtime
    ;;
  memory-map)
    run_memory_map
    ;;
  memory-heap)
    run_memory_heap
    ;;
  paging)
    run_paging
    ;;
  physical-allocator)
    run_physical_allocator
    ;;
  persistent-save)
    run_persistent_save
    ;;
  file-layer)
    run_file_layer
    ;;
  swarm-evidence)
    run_swarm_evidence
    ;;
  public-demo)
    run_public_demo
    ;;
  video-capture-demo)
    run_video_capture_demo
    ;;
  real-agent-swarm-run)
    run_real_agent_swarm_run
    ;;
  google-parity-audit)
    run_google_parity_audit
    ;;
  doom-init)
    run_doom_init
    ;;
  doom-frame)
    run_doom_frame
    ;;
  doom-os-bridge)
    run_doom_os_bridge
    ;;
  freedoom-host)
    run_freedoom_host
    ;;
  freedoom-qemu)
    run_freedoom_qemu
    ;;
  doom-kernel-compile)
    run_doom_kernel_compile
    ;;
  doom-kernel-link)
    run_doom_kernel_link
    ;;
  doom-kernel-demo)
    run_doom_kernel_demo
    ;;
  doom-kernel-input)
    run_doom_kernel_input
    ;;
  interactive-input)
    run_interactive_input
    ;;
  irq)
    run_irq
    ;;
  irq-doom)
    run_irq_doom
    ;;
  playable)
    "$ROOT_DIR/tests/playable_test.sh"
    ;;
  live-display)
    run_live_display
    ;;
  hardening)
    run_hardening
    ;;
  assert-panic)
    run_assert_panic
    ;;
  all)
    "$0" sanity
    "$0" build
    "$0" boot
    "$0" display
    "$0" input
    "$0" timer
    "$0" runtime
    "$0" memory-map
    "$0" memory-heap
    "$0" paging
    "$0" physical-allocator
    "$0" persistent-save
    "$0" file-layer
    "$0" swarm-evidence
    "$0" doom-init
    "$0" doom-frame
    "$0" doom-os-bridge
    "$0" freedoom-host
    "$0" freedoom-qemu
    "$0" doom-kernel-compile
    "$0" doom-kernel-link
    "$0" doom-kernel-demo
    "$0" doom-kernel-input
    "$0" interactive-input
    "$0" irq
    "$0" irq-doom
    "$0" playable
    "$0" live-display
    "$0" public-demo
    "$0" video-capture-demo
    "$0" real-agent-swarm-run
    "$0" hardening
    "$0" assert-panic
    echo "ALL_GATES_PASS"
    "$0" google-parity-audit
    echo "ALL_PASS"
    ;;
  *)
    echo "Unknown target: $TARGET" >&2
    echo "Usage: $0 {sanity|deps|build|boot|display|input|timer|runtime|memory-map|memory-heap|paging|physical-allocator|persistent-save|file-layer|swarm-evidence|public-demo|video-capture-demo|real-agent-swarm-run|google-parity-audit|doom-init|doom-frame|doom-os-bridge|freedoom-host|freedoom-qemu|doom-kernel-compile|doom-kernel-link|doom-kernel-demo|doom-kernel-input|interactive-input|irq|irq-doom|playable|live-display|hardening|assert-panic|all}" >&2
    exit 2
    ;;
esac
