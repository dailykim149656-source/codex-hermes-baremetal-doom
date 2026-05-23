#include "serial.h"
#include "display.h"
#include "keyboard.h"
#include "timer.h"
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
        display_configure_from_multiboot(multiboot_info_addr);
        display_smoke_test();
        timer_smoke_test();
        runtime_smoke_test();
        doom_kernel_bridge_smoke_test();
#ifdef FREEDOOM_WAD_SMOKE
        freedoom_wad_probe_smoke_test();
#endif
#ifdef DOOM_KERNEL_DEMO_SMOKE
        doom_kernel_demo_smoke_test();
#else
        keyboard_smoke_test();
#endif
    } else {
        serial_write("BOOT_BAD_MAGIC\n");
    }

    for (;;) {
        __asm__ volatile ("hlt");
    }
}
