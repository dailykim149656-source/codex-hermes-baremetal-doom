#include "runtime.h"
#include "serial.h"

#include <stdint.h>

#define KMALLOC_ALIGNMENT 8u
#define RUNTIME_SMOKE_HEAP_SIZE 256u

static unsigned char runtime_smoke_heap[RUNTIME_SMOKE_HEAP_SIZE];
static unsigned char *heap_start;
static unsigned char *heap_end;
static unsigned char *heap_next;

static uintptr_t align_up_uintptr(uintptr_t value, uintptr_t alignment) {
    return (value + alignment - 1u) & ~(alignment - 1u);
}

void memory_init(void *start, size_t size) {
    uintptr_t raw_start = (uintptr_t)start;
    uintptr_t raw_end = raw_start + size;
    uintptr_t aligned_start = align_up_uintptr(raw_start, KMALLOC_ALIGNMENT);

    if (size == 0 || raw_end < raw_start || raw_end <= aligned_start) {
        heap_start = 0;
        heap_end = 0;
        heap_next = 0;
        return;
    }

    heap_start = (unsigned char *)aligned_start;
    heap_end = (unsigned char *)raw_end;
    heap_next = heap_start;
}

void *kmalloc(size_t size) {
    if (heap_next == 0 || size == 0) {
        return 0;
    }

    size_t aligned_size = (size + KMALLOC_ALIGNMENT - 1u) & ~(KMALLOC_ALIGNMENT - 1u);
    if (aligned_size < size || (size_t)(heap_end - heap_next) < aligned_size) {
        return 0;
    }

    void *allocation = heap_next;
    heap_next += aligned_size;
    return allocation;
}

void kfree(void *ptr) {
    (void)ptr;
}

static int runtime_memory_checks_pass(void) {
    char src[] = "doom";
    char dst[8];
    unsigned char pattern[4];
    unsigned char expected_pattern[4] = {0xA5u, 0xA5u, 0xA5u, 0xA5u};

    memset(dst, 0, sizeof(dst));
    memcpy(dst, src, strlen(src) + 1u);
    if (memcmp(dst, "doom", 5u) != 0) {
        return 0;
    }

    memset(pattern, 0xA5, sizeof(pattern));
    if (memcmp(pattern, expected_pattern, sizeof(pattern)) != 0) {
        return 0;
    }

    return strlen(dst) == 4u;
}

static int runtime_heap_checks_pass(void) {
    memory_init(runtime_smoke_heap, sizeof(runtime_smoke_heap));

    void *first = kmalloc(13u);
    void *second = kmalloc(32u);
    void *oom = kmalloc(sizeof(runtime_smoke_heap));

    if (first == 0 || second == 0) {
        return 0;
    }

    if ((((uintptr_t)first) & (KMALLOC_ALIGNMENT - 1u)) != 0 ||
        (((uintptr_t)second) & (KMALLOC_ALIGNMENT - 1u)) != 0) {
        return 0;
    }

    memset(first, 0x11, 13u);
    memset(second, 0x22, 32u);

    if (oom != 0) {
        return 0;
    }

    kfree(first);
    kfree(second);
    serial_write("KMALLOC_OOM_OK\n");
    return 1;
}

void runtime_smoke_test(void) {
    if (!runtime_memory_checks_pass()) {
        serial_write("RUNTIME_MEMORY_BAD\n");
        return;
    }

    serial_write("RUNTIME_MEMORY_OK\n");

    if (!runtime_heap_checks_pass()) {
        serial_write("RUNTIME_HEAP_BAD\n");
        return;
    }

    serial_write("RUNTIME_HEAP_OK\n");
    serial_write("RUNTIME_OK\n");
}
