#ifndef HERMES_OS_DOOM_SERIAL_H
#define HERMES_OS_DOOM_SERIAL_H

void serial_init(void);
void serial_write_char(char c);
void serial_write(const char *s);
void serial_write_hex32(unsigned int value);

#endif
