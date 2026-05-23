#ifndef TIMER_H
#define TIMER_H

#include <stdint.h>

void timer_init(void);
uint32_t timer_ticks_ms(void);
void timer_sleep_ms(uint32_t ms);
void timer_smoke_test(void);

#endif /* TIMER_H */
