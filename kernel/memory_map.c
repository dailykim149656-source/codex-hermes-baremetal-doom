#include "memory_map.h"

#include <stdint.h>

#include "multiboot.h"
#include "serial.h"

#define MULTIBOOT_MEMORY_AVAILABLE 1u
#define MIN_MMAP_ENTRY_SIZE 20u
#define KERNEL_HEAP_ALIGNMENT 4096u

extern char __kernel_start[];
extern char __kernel_end[];

static uint64_t align_up_u64(uint64_t value, uint64_t alignment) {
    uint64_t mask = alignment - 1u;

    if (value > UINT64_MAX - mask) {
        return UINT64_MAX;
    }

    return (value + mask) & ~mask;
}

static int select_heap_candidate(uint64_t base, uint64_t length, uint64_t min_base, size_t requested_size,
                                 unsigned int source, MemoryMapHeapRegion *region) {
    uint64_t end = base + length;
    uint64_t start;

    if (length == 0u || end < base) {
        return 0;
    }

    start = base > min_base ? base : min_base;
    start = align_up_u64(start, KERNEL_HEAP_ALIGNMENT);
    if (start == UINT64_MAX || start >= end || (uint64_t)requested_size > end - start || start > UINTPTR_MAX) {
        return 0;
    }

    region->base = (uintptr_t)start;
    region->size = requested_size;
    region->source = source;
    return 1;
}

static int find_heap_in_multiboot_mmap(const MultibootInfo *info, uint64_t min_base, size_t requested_size,
                                       MemoryMapHeapRegion *region) {
    uint32_t offset = 0;

    while (offset < info->mmap_length) {
        const MultibootMmapEntry *entry;
        uint32_t remaining = info->mmap_length - offset;
        uint32_t step;

        if (remaining < sizeof(uint32_t) || (info->mmap_addr + offset) < info->mmap_addr) {
            return 0;
        }

        entry = (const MultibootMmapEntry *)(uintptr_t)(info->mmap_addr + offset);
        if (entry->size < MIN_MMAP_ENTRY_SIZE) {
            return 0;
        }

        step = entry->size + sizeof(uint32_t);
        if (step < entry->size || step > remaining) {
            return 0;
        }

        if (entry->type == MULTIBOOT_MEMORY_AVAILABLE &&
            select_heap_candidate(entry->addr, entry->len, min_base, requested_size,
                                  MEMORY_MAP_HEAP_SOURCE_MULTIBOOT, region)) {
            return 1;
        }

        offset += step;
    }

    return 0;
}

static int find_heap_in_memory_fallback(const MultibootInfo *info, uint64_t min_base, size_t requested_size,
                                        MemoryMapHeapRegion *region) {
    uint64_t upper_bytes;

    if ((info->flags & MULTIBOOT_INFO_HAS_MEMORY) == 0u) {
        return 0;
    }

    upper_bytes = (uint64_t)info->mem_upper * 1024u;
    return select_heap_candidate(0x00100000u, upper_bytes, min_base, requested_size,
                                 MEMORY_MAP_HEAP_SOURCE_FALLBACK, region);
}

int memory_map_find_kernel_heap_region(unsigned int multiboot_info_addr, size_t requested_size,
                                       MemoryMapHeapRegion *region) {
    const MultibootInfo *info = (const MultibootInfo *)(uintptr_t)multiboot_info_addr;
    uint64_t min_base = align_up_u64((uint64_t)(uintptr_t)__kernel_end, KERNEL_HEAP_ALIGNMENT);

    if (region == 0 || requested_size == 0u || info == 0 || min_base == UINT64_MAX) {
        return 0;
    }

    region->base = 0;
    region->size = 0;
    region->source = MEMORY_MAP_HEAP_SOURCE_NONE;

    if ((info->flags & MULTIBOOT_INFO_HAS_MMAP) != 0u && info->mmap_addr != 0u && info->mmap_length != 0u &&
        find_heap_in_multiboot_mmap(info, min_base, requested_size, region)) {
        return 1;
    }

    return find_heap_in_memory_fallback(info, min_base, requested_size, region);
}

static void serial_write_hex64(uint64_t value) {
    static const char hex[] = "0123456789ABCDEF";

    serial_write("0x");
    for (int shift = 60; shift >= 0; shift -= 4) {
        serial_write_char(hex[(unsigned int)((value >> (unsigned int)shift) & 0xFu)]);
    }
}

static int range_contains(uint64_t base, uint64_t length, uint64_t inner_base, uint64_t inner_end) {
    uint64_t end = base + length;
    if (end < base || inner_end < inner_base) {
        return 0;
    }
    return inner_base >= base && inner_end <= end;
}

static void log_entry(uint32_t index, uint64_t base, uint64_t length, uint32_t type) {
    serial_write("MEMORY_MAP_ENTRY index=");
    serial_write_hex32(index);
    serial_write(" base=");
    serial_write_hex64(base);
    serial_write(" length=");
    serial_write_hex64(length);
    serial_write(" type=");
    serial_write_hex32(type);
    serial_write("\n");
}

static void log_kernel_bounds(void) {
    serial_write("MEMORY_MAP_KERNEL_START=");
    serial_write_hex32((unsigned int)(uintptr_t)__kernel_start);
    serial_write("\n");
    serial_write("MEMORY_MAP_KERNEL_END=");
    serial_write_hex32((unsigned int)(uintptr_t)__kernel_end);
    serial_write("\n");
}

static void memory_map_bad(const char *reason) {
    serial_write("MEMORY_MAP_BAD reason=");
    serial_write(reason);
    serial_write("\n");
}

static int parse_multiboot_mmap(const MultibootInfo *info, uint64_t *usable_total, uint32_t *entry_count,
                                uint32_t *available_count, int *kernel_contained) {
    uint32_t offset = 0;
    uint32_t index = 0;
    uint64_t kernel_start = (uint64_t)(uintptr_t)__kernel_start;
    uint64_t kernel_end = (uint64_t)(uintptr_t)__kernel_end;

    while (offset < info->mmap_length) {
        const MultibootMmapEntry *entry;
        uint32_t remaining = info->mmap_length - offset;
        uint32_t step;

        if (remaining < sizeof(uint32_t)) {
            memory_map_bad("mmap-truncated-size");
            return 0;
        }
        if ((info->mmap_addr + offset) < info->mmap_addr) {
            memory_map_bad("mmap-address-overflow");
            return 0;
        }

        entry = (const MultibootMmapEntry *)(uintptr_t)(info->mmap_addr + offset);
        if (entry->size < MIN_MMAP_ENTRY_SIZE) {
            memory_map_bad("mmap-entry-too-small");
            return 0;
        }

        step = entry->size + sizeof(uint32_t);
        if (step < entry->size || step > remaining) {
            memory_map_bad("mmap-entry-overrun");
            return 0;
        }

        log_entry(index, entry->addr, entry->len, entry->type);
        if (entry->type == MULTIBOOT_MEMORY_AVAILABLE) {
            uint64_t next_total = *usable_total + entry->len;
            if (next_total < *usable_total) {
                memory_map_bad("usable-total-overflow");
                return 0;
            }
            *usable_total = next_total;
            ++(*available_count);
            if (range_contains(entry->addr, entry->len, kernel_start, kernel_end)) {
                *kernel_contained = 1;
            }
        }

        offset += step;
        ++index;
    }

    if (index == 0u) {
        memory_map_bad("mmap-empty");
        return 0;
    }
    *entry_count = index;

    return 1;
}

static int parse_memory_fallback(const MultibootInfo *info, uint64_t *usable_total, uint32_t *entry_count,
                                 uint32_t *available_count, int *kernel_contained) {
    uint64_t lower_bytes;
    uint64_t upper_bytes;
    uint64_t kernel_start = (uint64_t)(uintptr_t)__kernel_start;
    uint64_t kernel_end = (uint64_t)(uintptr_t)__kernel_end;

    if ((info->flags & MULTIBOOT_INFO_HAS_MEMORY) == 0u) {
        memory_map_bad("memory-info-missing");
        return 0;
    }

    lower_bytes = (uint64_t)info->mem_lower * 1024u;
    upper_bytes = (uint64_t)info->mem_upper * 1024u;
    serial_write("MEMORY_MAP_FALLBACK_MEM_LOWER_KB=");
    serial_write_hex32(info->mem_lower);
    serial_write("\n");
    serial_write("MEMORY_MAP_FALLBACK_MEM_UPPER_KB=");
    serial_write_hex32(info->mem_upper);
    serial_write("\n");

    log_entry(0u, 0u, lower_bytes, MULTIBOOT_MEMORY_AVAILABLE);
    log_entry(1u, 0x00100000u, upper_bytes, MULTIBOOT_MEMORY_AVAILABLE);
    *usable_total = lower_bytes + upper_bytes;
    *entry_count = 2u;
    *available_count = 2u;
    if (range_contains(0x00100000u, upper_bytes, kernel_start, kernel_end)) {
        *kernel_contained = 1;
    }
    return 1;
}

void memory_map_smoke_test(unsigned int multiboot_info_addr) {
    const MultibootInfo *info = (const MultibootInfo *)(uintptr_t)multiboot_info_addr;
    uint64_t usable_total = 0;
    uint32_t entry_count = 0;
    uint32_t available_count = 0;
    int kernel_contained = 0;
    int ok;

    serial_write("MEMORY_MAP_SMOKE_START\n");
    serial_write("MEMORY_MAP_INFO_ADDR=");
    serial_write_hex32(multiboot_info_addr);
    serial_write("\n");

    if (info == 0) {
        memory_map_bad("info-null");
        return;
    }

    serial_write("MEMORY_MAP_FLAGS=");
    serial_write_hex32(info->flags);
    serial_write("\n");
    serial_write("MEMORY_MAP_MEM_LOWER_KB=");
    serial_write_hex32(info->mem_lower);
    serial_write("\n");
    serial_write("MEMORY_MAP_MEM_UPPER_KB=");
    serial_write_hex32(info->mem_upper);
    serial_write("\n");
    serial_write("MEMORY_MAP_MMAP_ADDR=");
    serial_write_hex32(info->mmap_addr);
    serial_write("\n");
    serial_write("MEMORY_MAP_MMAP_LENGTH=");
    serial_write_hex32(info->mmap_length);
    serial_write("\n");
    log_kernel_bounds();

    if ((info->flags & MULTIBOOT_INFO_HAS_MMAP) != 0u && info->mmap_addr != 0u && info->mmap_length != 0u) {
        serial_write("MEMORY_MAP_SOURCE=MULTIBOOT\n");
        ok = parse_multiboot_mmap(info, &usable_total, &entry_count, &available_count, &kernel_contained);
    } else {
        serial_write("MEMORY_MAP_SOURCE=FALLBACK\n");
        ok = parse_memory_fallback(info, &usable_total, &entry_count, &available_count, &kernel_contained);
    }

    if (!ok) {
        return;
    }

    serial_write("MEMORY_MAP_USABLE_TOTAL=");
    serial_write_hex64(usable_total);
    serial_write("\n");
    serial_write("MEMORY_MAP_ENTRY_COUNT=");
    serial_write_hex32(entry_count);
    serial_write("\n");
    serial_write("MEMORY_MAP_AVAILABLE_COUNT=");
    serial_write_hex32(available_count);
    serial_write("\n");

    if (entry_count == 0u || available_count == 0u || !kernel_contained ||
        (uintptr_t)__kernel_end <= (uintptr_t)__kernel_start) {
        memory_map_bad("kernel-range");
        return;
    }

    serial_write("MEMORY_MAP_KERNEL_RESERVED_OK\n");
    serial_write("MEMORY_MAP_OK\n");
}
