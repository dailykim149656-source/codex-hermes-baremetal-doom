#ifndef HERMES_OS_DOOM_MEMORY_MAP_H
#define HERMES_OS_DOOM_MEMORY_MAP_H

#include <stddef.h>
#include <stdint.h>

#define MEMORY_MAP_HEAP_SOURCE_NONE 0u
#define MEMORY_MAP_HEAP_SOURCE_MULTIBOOT 1u
#define MEMORY_MAP_HEAP_SOURCE_FALLBACK 2u

typedef struct MemoryMapHeapRegion {
    uintptr_t base;
    size_t size;
    unsigned int source;
} MemoryMapHeapRegion;

int memory_map_find_kernel_heap_region(unsigned int multiboot_info_addr, size_t requested_size,
                                       MemoryMapHeapRegion *region);
void memory_map_smoke_test(unsigned int multiboot_info_addr);

#endif /* HERMES_OS_DOOM_MEMORY_MAP_H */
