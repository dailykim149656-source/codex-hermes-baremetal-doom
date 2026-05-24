.section .text

.global interrupt_default_stub
.type interrupt_default_stub, @function
interrupt_default_stub:
    cld
    pushal
    call interrupts_handle_default
    popal
    iret
.size interrupt_default_stub, . - interrupt_default_stub

.global irq0_stub
.type irq0_stub, @function
irq0_stub:
    cld
    pushal
    call interrupts_handle_irq0
    popal
    iret
.size irq0_stub, . - irq0_stub

.global irq1_stub
.type irq1_stub, @function
irq1_stub:
    cld
    pushal
    call interrupts_handle_irq1
    popal
    iret
.size irq1_stub, . - irq1_stub

.section .note.GNU-stack,"",@progbits
