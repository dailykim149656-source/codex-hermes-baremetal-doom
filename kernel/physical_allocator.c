#include "physical_allocator.h"

#include <stddef.h>
#include <stdint.h>

#include "memory_map.h"
#include "serial.h"

#define PHYS_PAGE_SIZE 4096u
#define PHYS_ALLOC_PAGES 16u
#define PHYS_ALLOC_REGION_SIZE (PHYS_PAGE_SIZE * PHYS_ALLOC_PAGES)

static uintptr_t free_pages[PHYS_ALLOC_PAGES];
static size_t free_page_count;

static void physical_allocator_bad(const char *reason) {
    serial_write("PHYS_ALLOC_BAD reason=");
    serial_write(reason);
    serial_write("\n");
}

static int physical_allocator_init(uintptr_t base) {
    if ((base & (PHYS_PAGE_SIZE - 1u)) != 0u) {
        return 0;
    }

    for (size_t i = 0; i < PHYS_ALLOC_PAGES; ++i) {
        free_pages[i] = base + ((PHYS_ALLOC_PAGES - 1u - i) * PHYS_PAGE_SIZE);
    }
    free_page_count = PHYS_ALLOC_PAGES;
    return 1;
}

static uintptr_t physical_page_alloc(void) {
    if (free_page_count == 0u) {
        return 0u;
    }
    --free_page_count;
    return free_pages[free_page_count];
}

static int physical_page_free(uintptr_t page) {
    if ((page & (PHYS_PAGE_SIZE - 1u)) != 0u || free_page_count >= PHYS_ALLOC_PAGES) {
        return 0;
    }

    free_pages[free_page_count] = page;
    ++free_page_count;
    return 1;
}

static void log_source(unsigned int source) {
    if (source == MEMORY_MAP_HEAP_SOURCE_MULTIBOOT) {
        serial_write("PHYS_ALLOC_SOURCE=MULTIBOOT\n");
    } else if (source == MEMORY_MAP_HEAP_SOURCE_FALLBACK) {
        serial_write("PHYS_ALLOC_SOURCE=FALLBACK\n");
    } else {
        serial_write("PHYS_ALLOC_SOURCE=NONE\n");
    }
}

void physical_allocator_smoke_test(unsigned int multiboot_info_addr) {
    MemoryMapHeapRegion region;
    uintptr_t first;
    uintptr_t second;
    uintptr_t reused;
    uintptr_t exhausted = 0u;

    serial_write("PHYS_ALLOC_SMOKE_START\n");

    if (!memory_map_find_kernel_heap_region(multiboot_info_addr, PHYS_ALLOC_REGION_SIZE, &region)) {
        physical_allocator_bad("region");
        return;
    }

    if (!physical_allocator_init(region.base)) {
        physical_allocator_bad("init");
        return;
    }

    log_source(region.source);
    serial_write("PHYS_ALLOC_REGION_BASE=");
    serial_write_hex32((unsigned int)region.base);
    serial_write("\n");
    serial_write("PHYS_ALLOC_REGION_BYTES=");
    serial_write_hex32((unsigned int)region.size);
    serial_write("\n");
    serial_write("PHYS_ALLOC_PAGE_COUNT=");
    serial_write_hex32((unsigned int)PHYS_ALLOC_PAGES);
    serial_write("\n");

    first = physical_page_alloc();
    second = physical_page_alloc();
    if (first == 0u || second == 0u || first == second ||
        (first & (PHYS_PAGE_SIZE - 1u)) != 0u || (second & (PHYS_PAGE_SIZE - 1u)) != 0u) {
        physical_allocator_bad("alloc");
        return;
    }

    serial_write("PHYS_ALLOC_PAGE_A=");
    serial_write_hex32((unsigned int)first);
    serial_write("\n");
    serial_write("PHYS_ALLOC_PAGE_B=");
    serial_write_hex32((unsigned int)second);
    serial_write("\n");

    if (!physical_page_free(first)) {
        physical_allocator_bad("free");
        return;
    }

    reused = physical_page_alloc();
    if (reused != first) {
        physical_allocator_bad("reuse");
        return;
    }

    for (size_t i = 0; i < PHYS_ALLOC_PAGES - 2u; ++i) {
        if (physical_page_alloc() == 0u) {
            physical_allocator_bad("drain");
            return;
        }
    }
    exhausted = physical_page_alloc();
    if (exhausted != 0u) {
        physical_allocator_bad("oom");
        return;
    }

    serial_write("PHYS_ALLOC_FREE_REUSE_OK\n");
    serial_write("PHYS_ALLOC_OOM_OK\n");
    serial_write("PHYS_ALLOC_OK\n");
}
