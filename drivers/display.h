#ifndef DISPLAY_H
#define DISPLAY_H

void display_init(void);
void display_write_text(const char *text, unsigned char color, unsigned int row, unsigned int col);
unsigned int display_checksum(void);
void display_smoke_test(void);

#endif /* DISPLAY_H */
