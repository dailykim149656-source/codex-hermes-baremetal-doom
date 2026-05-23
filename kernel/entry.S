/* Minimal Multiboot v1 entry for QEMU -kernel.
 * The Multiboot header lets QEMU load this ELF directly without GRUB for
 * the first boot smoke test. The kernel then switches to C at kernel_main.
 */

.set MULTIBOOT_MAGIC, 0x1BADB002
#ifdef MULTIBOOT_FRAMEBUFFER
.set MULTIBOOT_FLAGS, 0x00000007        /* align modules, memory info, video mode */
#else
.set MULTIBOOT_FLAGS, 0x00000003        /* align modules, memory info */
#endif
.set MULTIBOOT_CHECKSUM, -(MULTIBOOT_MAGIC + MULTIBOOT_FLAGS)

.section .multiboot,"a"
.align 4
.long MULTIBOOT_MAGIC
.long MULTIBOOT_FLAGS
.long MULTIBOOT_CHECKSUM
#ifdef MULTIBOOT_FRAMEBUFFER
.long 0                                 /* header_addr */
.long 0                                 /* load_addr */
.long 0                                 /* load_end_addr */
.long 0                                 /* bss_end_addr */
.long 0                                 /* entry_addr */
.long 0                                 /* mode_type: linear graphics */
.long 320                               /* width */
.long 200                               /* height */
.long 32                                /* depth */
#endif

.section .bss
.align 16
stack_bottom:
.skip 16384
stack_top:

.section .text
.global _start
.type _start, @function
_start:
    mov $stack_top, %esp
    push %ebx        /* multiboot info pointer */
    push %eax        /* multiboot magic */
    call kernel_main

.hang:
    cli
    hlt
    jmp .hang

.size _start, . - _start

.section .note.GNU-stack,"",@progbits
