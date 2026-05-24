#include "paging.h"

#include <stdint.h>

#include "serial.h"

#define PAGE_SIZE 4096u
#define PAGE_TABLE_ENTRIES 1024u
#define PAGE_PRESENT 0x001u
#define PAGE_WRITABLE 0x002u
#define CR0_PAGING 0x80000000u
#define PAGING_SCRATCH_ADDR 0x00300000u

static uint32_t page_directory[PAGE_TABLE_ENTRIES] __attribute__((aligned(PAGE_SIZE)));
static uint32_t first_page_table[PAGE_TABLE_ENTRIES] __attribute__((aligned(PAGE_SIZE)));

static void paging_bad(const char *reason) {
    serial_write("PAGING_BAD reason=");
    serial_write(reason);
    serial_write("\n");
}

static void load_page_directory(uint32_t physical_addr) {
    __asm__ volatile("mov %0, %%cr3" : : "r"(physical_addr) : "memory");
}

static uint32_t read_cr0(void) {
    uint32_t value;
    __asm__ volatile("mov %%cr0, %0" : "=r"(value));
    return value;
}

static void write_cr0(uint32_t value) {
    __asm__ volatile("mov %0, %%cr0" : : "r"(value) : "memory");
}

void paging_smoke_test(void) {
    volatile uint32_t *scratch = (volatile uint32_t *)(uintptr_t)PAGING_SCRATCH_ADDR;

    serial_write("PAGING_SMOKE_START\n");

    for (uint32_t i = 0; i < PAGE_TABLE_ENTRIES; ++i) {
        page_directory[i] = 0u;
        first_page_table[i] = (i * PAGE_SIZE) | PAGE_PRESENT | PAGE_WRITABLE;
    }

    page_directory[0] = ((uint32_t)(uintptr_t)first_page_table) | PAGE_PRESENT | PAGE_WRITABLE;

    serial_write("PAGING_IDENTITY_BASE=");
    serial_write_hex32(0u);
    serial_write("\n");
    serial_write("PAGING_IDENTITY_BYTES=");
    serial_write_hex32(PAGE_TABLE_ENTRIES * PAGE_SIZE);
    serial_write("\n");
    serial_write("PAGING_DIRECTORY=");
    serial_write_hex32((unsigned int)(uintptr_t)page_directory);
    serial_write("\n");
    serial_write("PAGING_TABLE0=");
    serial_write_hex32((unsigned int)(uintptr_t)first_page_table);
    serial_write("\n");

    load_page_directory((uint32_t)(uintptr_t)page_directory);
    write_cr0(read_cr0() | CR0_PAGING);

    if ((read_cr0() & CR0_PAGING) == 0u) {
        paging_bad("cr0");
        return;
    }

    *scratch = 0x50414745u;
    if (*scratch != 0x50414745u) {
        paging_bad("identity-write");
        return;
    }

    serial_write("PAGING_ENABLED_OK\n");
    serial_write("PAGING_IDENTITY_WRITE_OK\n");
    serial_write("PAGING_OK\n");
}
