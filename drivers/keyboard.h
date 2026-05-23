#ifndef KEYBOARD_H
#define KEYBOARD_H

void keyboard_init(void);
int keyboard_read_scancode(unsigned char *scancode);
void keyboard_smoke_test(void);

#endif /* KEYBOARD_H */
