#ifndef HERMES_OS_DOOM_INTERRUPTS_H
#define HERMES_OS_DOOM_INTERRUPTS_H

#include <stdint.h>

void interrupts_smoke_test(void);
void interrupts_runtime_start(void);
void interrupts_runtime_stop(void);
uint32_t interrupts_timer_ticks(void);
uint32_t interrupts_timer_ticks_ms(void);
uint32_t interrupts_keyboard_events(void);
unsigned char interrupts_keyboard_last_scancode(void);
int interrupts_keyboard_pop_scancode(unsigned char *scancode);

#endif /* HERMES_OS_DOOM_INTERRUPTS_H */
