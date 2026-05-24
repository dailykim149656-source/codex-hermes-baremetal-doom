#include "serial.h"
#include "display.h"
#include "keyboard.h"
#include "timer.h"
#ifdef IRQ_SMOKE
#include "interrupts.h"
#endif
#ifdef MEMORY_MAP_SMOKE
#include "memory_map.h"
#endif
#ifdef MEMORY_HEAP_SMOKE
#include "memory_heap.h"
#endif
#ifdef PAGING_SMOKE
#include "paging.h"
#endif
#ifdef PHYSICAL_ALLOC_SMOKE
#include "physical_allocator.h"
#endif
#ifdef PERSISTENT_SAVE_SMOKE
#include "persistent_save.h"
#endif
#ifdef FILE_LAYER_SMOKE
#include "file_smoke.h"
#endif
#include "runtime.h"
#include "doom_kernel_smoke.h"
#ifdef FREEDOOM_WAD_SMOKE
#include "freedoom_wad_probe.h"
#endif
#ifdef DOOM_KERNEL_DEMO_SMOKE
#include "doom_kernel_demo.h"
#endif

#define MULTIBOOT_BOOTLOADER_MAGIC 0x2BADB002u

void kernel_main(unsigned int multiboot_magic, unsigned int multiboot_info_addr) {
#if defined(IRQ_SMOKE) || defined(FILE_LAYER_SMOKE) || defined(PERSISTENT_SAVE_SMOKE)
    (void)multiboot_info_addr;
#endif
    serial_init();
    serial_write("KERNEL_START\n");
    serial_write("MULTIBOOT_MAGIC=");
    serial_write_hex32(multiboot_magic);
    serial_write("\n");
    serial_write("MULTIBOOT_INFO=");
    serial_write_hex32(multiboot_info_addr);
    serial_write("\n");

    if (multiboot_magic == MULTIBOOT_BOOTLOADER_MAGIC) {
        serial_write("BOOT_OK\n");
#ifdef IRQ_SMOKE
        interrupts_smoke_test();
#elif defined(MEMORY_HEAP_SMOKE)
        memory_heap_smoke_test(multiboot_info_addr);
#elif defined(PAGING_SMOKE)
        paging_smoke_test();
#elif defined(PHYSICAL_ALLOC_SMOKE)
        physical_allocator_smoke_test(multiboot_info_addr);
#elif defined(PERSISTENT_SAVE_SMOKE)
        persistent_save_smoke_test();
#elif defined(MEMORY_MAP_SMOKE)
        memory_map_smoke_test(multiboot_info_addr);
#elif defined(FILE_LAYER_SMOKE)
        file_layer_smoke_test();
#else
        display_configure_from_multiboot(multiboot_info_addr);
        display_smoke_test();
        timer_smoke_test();
        runtime_smoke_test();
#ifndef DOOM_KERNEL_IRQ_SMOKE
        doom_kernel_bridge_smoke_test();
#endif
#ifdef FREEDOOM_WAD_SMOKE
        freedoom_wad_probe_smoke_test();
#endif
#ifdef DOOM_KERNEL_DEMO_SMOKE
        doom_kernel_demo_smoke_test();
#else
        keyboard_smoke_test();
#endif
#endif
    } else {
        serial_write("BOOT_BAD_MAGIC\n");
    }

    for (;;) {
        __asm__ volatile ("hlt");
    }
}
