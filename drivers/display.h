#ifndef DISPLAY_H
#define DISPLAY_H

void display_init(void);
void display_configure_from_multiboot(unsigned int multiboot_info_addr);
void display_write_text(const char *text, unsigned char color, unsigned int row, unsigned int col);
unsigned int display_checksum(void);
int display_has_live_framebuffer(void);
int display_blit_argb32_frame(const unsigned int *pixels, unsigned int width, unsigned int height);
unsigned int display_live_frame_count(void);
unsigned int display_live_last_checksum(void);
void display_smoke_test(void);

#endif /* DISPLAY_H */
