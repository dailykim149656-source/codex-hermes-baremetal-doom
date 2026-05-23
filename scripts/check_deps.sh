#!/usr/bin/env bash
set -euo pipefail

missing=0
check_required() {
  local cmd="$1"
  if command -v "$cmd" >/dev/null 2>&1; then
    printf 'OK      %s -> %s\n' "$cmd" "$(command -v "$cmd")"
  else
    printf 'MISSING %s\n' "$cmd" >&2
    missing=1
  fi
}

check_optional_boot() {
  local cmd="$1"
  if command -v "$cmd" >/dev/null 2>&1; then
    printf 'OK      %s -> %s\n' "$cmd" "$(command -v "$cmd")"
  else
    printf 'MISSING %s (required for ./evaluate.sh boot)\n' "$cmd" >&2
    missing=4
  fi
}

check_required make
check_required gcc
check_required ld
check_required objcopy
check_required file
check_required timeout
check_required python3
check_required curl
check_optional_boot qemu-system-x86_64

if ! gcc -m32 -ffreestanding -x c - -c -o /tmp/hermes_os_doom_m32_check.o >/tmp/hermes_os_doom_m32_check.log 2>&1 <<'C'
void hermes_os_doom_m32_check(void) {}
C
then
  printf 'MISSING gcc -m32 support\n' >&2
  cat /tmp/hermes_os_doom_m32_check.log >&2
  missing=1
else
  printf 'OK      gcc -m32 freestanding compile\n'
fi
rm -f /tmp/hermes_os_doom_m32_check.o /tmp/hermes_os_doom_m32_check.log

if [ "$missing" -eq 0 ]; then
  echo 'DEPS_OK'
  exit 0
fi

if [ "$missing" -eq 4 ]; then
  echo 'DEPS_PARTIAL: build dependencies are present, QEMU boot dependency is missing.' >&2
  exit 4
fi

echo 'DEPS_MISSING: install missing required build tools.' >&2
exit 1
