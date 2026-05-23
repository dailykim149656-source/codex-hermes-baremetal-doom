#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
BUILD_DIR="$ROOT_DIR/build/assert-panic"
LOG_FILE="$LOG_DIR/assert-panic.log"
mkdir -p "$LOG_DIR"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"
rm -f "$LOG_FILE"

cd "$ROOT_DIR"

cat > "$BUILD_DIR/assert_panic_test.c" <<'C'
#include <stddef.h>
#include <string.h>

static char serial_log[512];
static size_t serial_len;
static int abort_called;

void serial_write(const char *text) {
    size_t n = strlen(text);
    if (serial_len + n >= sizeof(serial_log)) {
        n = sizeof(serial_log) - serial_len - 1u;
    }
    memcpy(serial_log + serial_len, text, n);
    serial_len += n;
    serial_log[serial_len] = '\0';
}

void test_abort(void) {
    abort_called = 1;
}

#define abort test_abort
#include "assert.h"
#undef abort

int main(void) {
    assert(1 == 1);
    if (abort_called) return 1;
    if (serial_len != 0u) return 2;

    assert(2 == 3);
    if (!abort_called) return 3;
    if (strstr(serial_log, "KERNEL_ASSERT_FAIL") == 0) return 4;
    if (strstr(serial_log, "2 == 3") == 0) return 5;
    if (strstr(serial_log, "assert_panic_test.c") == 0) return 6;
    return 0;
}
C

cat > "$BUILD_DIR/assert_ndebug_test.c" <<'C'
#define NDEBUG
#include <stddef.h>

static int side_effect;
void serial_write(const char *text) { (void)text; }
void test_abort(void) { side_effect = -100; }

#define abort test_abort
#include "assert.h"
#undef abort

int main(void) {
    assert(++side_effect == 0);
    return side_effect == 0 ? 0 : 1;
}
C

gcc -std=c99 -Wall -Wextra -Werror \
  -Iports/doomgeneric/kernel_compat/include \
  "$BUILD_DIR/assert_panic_test.c" \
  -o "$BUILD_DIR/assert_panic_test" \
  >> "$LOG_FILE" 2>&1
"$BUILD_DIR/assert_panic_test" >> "$LOG_FILE" 2>&1

gcc -std=c99 -Wall -Wextra -Werror \
  -Iports/doomgeneric/kernel_compat/include \
  "$BUILD_DIR/assert_ndebug_test.c" \
  -o "$BUILD_DIR/assert_ndebug_test" \
  >> "$LOG_FILE" 2>&1
"$BUILD_DIR/assert_ndebug_test" >> "$LOG_FILE" 2>&1

echo "ASSERT_PANIC_OK" | tee -a "$LOG_FILE"
