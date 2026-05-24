#include "memory_heap.h"

#include <stdint.h>

#include "memory_map.h"
#include "runtime.h"
#include "serial.h"

#define MEMORY_HEAP_SMOKE_SIZE (64u * 1024u)
#define MEMORY_HEAP_ALIGNMENT 4096u
#define KMALLOC_EXPECTED_ALIGNMENT 8u

extern char __kernel_end[];

static void memory_heap_bad(const char *reason) {
    serial_write("MEMORY_HEAP_BAD reason=");
    serial_write(reason);
    serial_write("\n");
}

static int allocation_in_region(const void *ptr, size_t size, const MemoryMapHeapRegion *region) {
    uintptr_t start = (uintptr_t)ptr;
    uintptr_t end = start + size;
    uintptr_t region_end = region->base + region->size;

    if (ptr == 0 || end < start || region_end < region->base) {
        return 0;
    }

    return start >= region->base && end <= region_end;
}

static int allocation_is_aligned(const void *ptr) {
    return (((uintptr_t)ptr) & (KMALLOC_EXPECTED_ALIGNMENT - 1u)) == 0u;
}

static int allocation_write_check(void *ptr, size_t size, unsigned char value) {
    unsigned char *bytes = (unsigned char *)ptr;

    if (ptr == 0 || size == 0u) {
        return 0;
    }

    memset(ptr, value, size);
    return bytes[0] == value && bytes[size - 1u] == value;
}

static void log_source(unsigned int source) {
    if (source == MEMORY_MAP_HEAP_SOURCE_MULTIBOOT) {
        serial_write("MEMORY_HEAP_SOURCE=MULTIBOOT\n");
    } else if (source == MEMORY_MAP_HEAP_SOURCE_FALLBACK) {
        serial_write("MEMORY_HEAP_SOURCE=FALLBACK\n");
    } else {
        serial_write("MEMORY_HEAP_SOURCE=NONE\n");
    }
}

void memory_heap_smoke_test(unsigned int multiboot_info_addr) {
    MemoryMapHeapRegion region;
    void *first;
    void *second;
    void *third;
    void *oom;

    serial_write("MEMORY_HEAP_SMOKE_START\n");

    if (!memory_map_find_kernel_heap_region(multiboot_info_addr, MEMORY_HEAP_SMOKE_SIZE, &region)) {
        memory_heap_bad("region");
        return;
    }

    log_source(region.source);
    serial_write("MEMORY_HEAP_KERNEL_END=");
    serial_write_hex32((unsigned int)(uintptr_t)__kernel_end);
    serial_write("\n");
    serial_write("MEMORY_HEAP_BASE=");
    serial_write_hex32((unsigned int)region.base);
    serial_write("\n");
    serial_write("MEMORY_HEAP_SIZE=");
    serial_write_hex32((unsigned int)region.size);
    serial_write("\n");

    if (region.base < (uintptr_t)__kernel_end || (region.base & (MEMORY_HEAP_ALIGNMENT - 1u)) != 0u ||
        region.size != MEMORY_HEAP_SMOKE_SIZE) {
        memory_heap_bad("region-bounds");
        return;
    }

    memory_init((void *)region.base, region.size);

    first = kmalloc(4096u);
    second = kmalloc(8192u);
    third = kmalloc(16384u);
    if (!allocation_in_region(first, 4096u, &region) || !allocation_in_region(second, 8192u, &region) ||
        !allocation_in_region(third, 16384u, &region)) {
        memory_heap_bad("alloc-range");
        return;
    }

    if (!allocation_is_aligned(first) || !allocation_is_aligned(second) || !allocation_is_aligned(third)) {
        memory_heap_bad("alloc-align");
        return;
    }

    if (!allocation_write_check(first, 4096u, 0x31u) || !allocation_write_check(second, 8192u, 0x32u) ||
        !allocation_write_check(third, 16384u, 0x33u)) {
        memory_heap_bad("write-check");
        return;
    }

    serial_write("MEMORY_HEAP_ALIGNED_OK\n");
    serial_write("MEMORY_HEAP_ALLOC_A=");
    serial_write_hex32((unsigned int)(uintptr_t)first);
    serial_write("\n");
    serial_write("MEMORY_HEAP_ALLOC_B=");
    serial_write_hex32((unsigned int)(uintptr_t)second);
    serial_write("\n");
    serial_write("MEMORY_HEAP_ALLOC_C=");
    serial_write_hex32((unsigned int)(uintptr_t)third);
    serial_write("\n");

    oom = kmalloc(region.size);
    if (oom != 0) {
        memory_heap_bad("oom");
        return;
    }

    serial_write("MEMORY_HEAP_OOM_OK\n");
    serial_write("MEMORY_HEAP_OK\n");
}
