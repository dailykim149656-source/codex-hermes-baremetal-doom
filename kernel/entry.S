/* Minimal Multiboot v1 entry for QEMU -kernel.
 * The Multiboot header lets QEMU load this ELF directly without GRUB for
 * the first boot smoke test. The kernel then switches to C at kernel_main.
 */

.set MULTIBOOT_MAGIC, 0x1BADB002
.set MULTIBOOT_FLAGS, 0x00000003        /* align modules, request memory info */
.set MULTIBOOT_CHECKSUM, -(MULTIBOOT_MAGIC + MULTIBOOT_FLAGS)

.section .multiboot,"a"
.align 4
.long MULTIBOOT_MAGIC
.long MULTIBOOT_FLAGS
.long MULTIBOOT_CHECKSUM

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
