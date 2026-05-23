#include "display.h"
#include "serial.h"

#include <stdint.h>

#define VGA_WIDTH 80u
#define VGA_HEIGHT 25u
#define VGA_MEMORY ((volatile unsigned short *)0xB8000u)
#define VGA_COLOR_LIGHT_GREY_ON_BLUE 0x1Fu
#define VGA_COLOR_LIGHT_GREEN_ON_BLACK 0x0Au
#define MULTIBOOT_INFO_HAS_FRAMEBUFFER (1u << 12)
#define LIVE_SURFACE_NONE 0u
#define LIVE_SURFACE_FRAMEBUFFER 1u
#define LIVE_SURFACE_VGA_TEXT 2u

typedef struct __attribute__((packed)) MultibootInfo {
    uint32_t flags;
    uint32_t mem_lower;
    uint32_t mem_upper;
    uint32_t boot_device;
    uint32_t cmdline;
    uint32_t mods_count;
    uint32_t mods_addr;
    uint32_t syms[4];
    uint32_t mmap_length;
    uint32_t mmap_addr;
    uint32_t drives_length;
    uint32_t drives_addr;
    uint32_t config_table;
    uint32_t boot_loader_name;
    uint32_t apm_table;
    uint32_t vbe_control_info;
    uint32_t vbe_mode_info;
    uint16_t vbe_mode;
    uint16_t vbe_interface_seg;
    uint16_t vbe_interface_off;
    uint16_t vbe_interface_len;
    uint64_t framebuffer_addr;
    uint32_t framebuffer_pitch;
    uint32_t framebuffer_width;
    uint32_t framebuffer_height;
    uint8_t framebuffer_bpp;
    uint8_t framebuffer_type;
    uint8_t framebuffer_red_field_position;
    uint8_t framebuffer_red_mask_size;
    uint8_t framebuffer_green_field_position;
    uint8_t framebuffer_green_mask_size;
    uint8_t framebuffer_blue_field_position;
    uint8_t framebuffer_blue_mask_size;
} MultibootInfo;

typedef struct LiveFramebuffer {
    uintptr_t addr;
    uint32_t pitch;
    uint32_t width;
    uint32_t height;
    uint8_t bpp;
    uint8_t type;
    uint8_t red_pos;
    uint8_t red_size;
    uint8_t green_pos;
    uint8_t green_size;
    uint8_t blue_pos;
    uint8_t blue_size;
    int available;
} LiveFramebuffer;

static LiveFramebuffer live_fb;
static unsigned int live_surface_mode;
static unsigned int live_frame_count;
static unsigned int live_last_checksum;

static unsigned short vga_entry(char c, unsigned char color) {
    return (unsigned short)c | ((unsigned short)color << 8);
}

void display_init(void) {
    for (unsigned int i = 0; i < VGA_WIDTH * VGA_HEIGHT; ++i) {
        VGA_MEMORY[i] = vga_entry(' ', VGA_COLOR_LIGHT_GREY_ON_BLUE);
    }
}

void display_configure_from_multiboot(unsigned int multiboot_info_addr) {
    const MultibootInfo *info = (const MultibootInfo *)(uintptr_t)multiboot_info_addr;

    live_fb.available = 0;
    live_surface_mode = LIVE_SURFACE_NONE;
    live_frame_count = 0;
    live_last_checksum = 0;

    if (info == 0 || (info->flags & MULTIBOOT_INFO_HAS_FRAMEBUFFER) == 0u) {
        serial_write("DISPLAY_FRAMEBUFFER_MISSING\n");
        live_surface_mode = LIVE_SURFACE_VGA_TEXT;
        serial_write("DISPLAY_LIVE_SURFACE=VGA_TEXT\n");
        serial_write("DISPLAY_LIVE_SURFACE_OK\n");
        return;
    }

    if ((info->framebuffer_addr >> 32u) != 0u) {
        serial_write("DISPLAY_FRAMEBUFFER_ADDR_HIGH_UNSUPPORTED\n");
        live_surface_mode = LIVE_SURFACE_VGA_TEXT;
        serial_write("DISPLAY_LIVE_SURFACE=VGA_TEXT\n");
        serial_write("DISPLAY_LIVE_SURFACE_OK\n");
        return;
    }

    live_fb.addr = (uintptr_t)(uint32_t)info->framebuffer_addr;
    live_fb.pitch = info->framebuffer_pitch;
    live_fb.width = info->framebuffer_width;
    live_fb.height = info->framebuffer_height;
    live_fb.bpp = info->framebuffer_bpp;
    live_fb.type = info->framebuffer_type;
    live_fb.red_pos = info->framebuffer_red_field_position;
    live_fb.red_size = info->framebuffer_red_mask_size;
    live_fb.green_pos = info->framebuffer_green_field_position;
    live_fb.green_size = info->framebuffer_green_mask_size;
    live_fb.blue_pos = info->framebuffer_blue_field_position;
    live_fb.blue_size = info->framebuffer_blue_mask_size;

    if (live_fb.addr == 0u || live_fb.pitch == 0u || live_fb.width == 0u || live_fb.height == 0u ||
        live_fb.type != 1u || (live_fb.bpp != 24u && live_fb.bpp != 32u)) {
        serial_write("DISPLAY_FRAMEBUFFER_UNSUPPORTED\n");
        serial_write("DISPLAY_FRAMEBUFFER_TYPE=");
        serial_write_hex32(live_fb.type);
        serial_write("\n");
        serial_write("DISPLAY_FRAMEBUFFER_BPP=");
        serial_write_hex32(live_fb.bpp);
        serial_write("\n");
        live_surface_mode = LIVE_SURFACE_VGA_TEXT;
        serial_write("DISPLAY_LIVE_SURFACE=VGA_TEXT\n");
        serial_write("DISPLAY_LIVE_SURFACE_OK\n");
        return;
    }

    live_fb.available = 1;
    live_surface_mode = LIVE_SURFACE_FRAMEBUFFER;
    serial_write("DISPLAY_FRAMEBUFFER_OK\n");
    serial_write("DISPLAY_LIVE_SURFACE=FRAMEBUFFER\n");
    serial_write("DISPLAY_LIVE_SURFACE_OK\n");
    serial_write("DISPLAY_FRAMEBUFFER_ADDR=");
    serial_write_hex32((unsigned int)live_fb.addr);
    serial_write("\n");
    serial_write("DISPLAY_FRAMEBUFFER_WIDTH=");
    serial_write_hex32(live_fb.width);
    serial_write("\n");
    serial_write("DISPLAY_FRAMEBUFFER_HEIGHT=");
    serial_write_hex32(live_fb.height);
    serial_write("\n");
    serial_write("DISPLAY_FRAMEBUFFER_PITCH=");
    serial_write_hex32(live_fb.pitch);
    serial_write("\n");
    serial_write("DISPLAY_FRAMEBUFFER_BPP=");
    serial_write_hex32(live_fb.bpp);
    serial_write("\n");
}

void display_write_text(const char *text, unsigned char color, unsigned int row, unsigned int col) {
    if (row >= VGA_HEIGHT || col >= VGA_WIDTH) {
        return;
    }

    unsigned int index = row * VGA_WIDTH + col;
    while (*text && index < VGA_WIDTH * VGA_HEIGHT) {
        VGA_MEMORY[index++] = vga_entry(*text++, color);
    }
}

unsigned int display_checksum(void) {
    unsigned int hash = 2166136261u;
    for (unsigned int i = 0; i < VGA_WIDTH * VGA_HEIGHT; ++i) {
        unsigned short cell = VGA_MEMORY[i];
        hash ^= (unsigned int)(cell & 0xFFu);
        hash *= 16777619u;
        hash ^= (unsigned int)((cell >> 8) & 0xFFu);
        hash *= 16777619u;
    }
    return hash;
}

int display_has_live_framebuffer(void) {
    return live_fb.available;
}

static uint32_t scale_color(unsigned int value, uint8_t mask_size, uint8_t shift) {
    uint32_t scaled;
    if (mask_size == 0u || mask_size > 8u) {
        return 0u;
    }
    scaled = (uint32_t)(value >> (8u - mask_size));
    return scaled << shift;
}

static uint32_t framebuffer_pixel_from_argb(uint32_t pixel) {
    unsigned int red = (pixel >> 16u) & 0xFFu;
    unsigned int green = (pixel >> 8u) & 0xFFu;
    unsigned int blue = pixel & 0xFFu;
    return scale_color(red, live_fb.red_size, live_fb.red_pos) |
           scale_color(green, live_fb.green_size, live_fb.green_pos) |
           scale_color(blue, live_fb.blue_size, live_fb.blue_pos);
}

static unsigned char vga_color_from_argb(uint32_t pixel) {
    unsigned int red = (pixel >> 16u) & 0xFFu;
    unsigned int green = (pixel >> 8u) & 0xFFu;
    unsigned int blue = pixel & 0xFFu;
    unsigned int brightness = (red + green + blue) / 3u;
    unsigned char color = 0u;

    if (blue > 85u) {
        color |= 1u;
    }
    if (green > 85u) {
        color |= 2u;
    }
    if (red > 85u) {
        color |= 4u;
    }
    if (brightness > 170u) {
        color |= 8u;
    }
    return color;
}

static int display_blit_vga_text_frame(const unsigned int *pixels, unsigned int width, unsigned int height) {
    unsigned int checksum = 2166136261u;

    for (unsigned int y = 0; y < VGA_HEIGHT; ++y) {
        unsigned int src_y = (y * height) / VGA_HEIGHT;
        for (unsigned int x = 0; x < VGA_WIDTH; ++x) {
            unsigned int src_x = (x * width) / VGA_WIDTH;
            uint32_t pixel = pixels[((uintptr_t)src_y * width) + src_x];
            unsigned char color = vga_color_from_argb(pixel);
            VGA_MEMORY[(y * VGA_WIDTH) + x] = vga_entry(' ', (unsigned char)(color << 4u));
            checksum ^= pixel;
            checksum *= 16777619u;
        }
    }

    ++live_frame_count;
    live_last_checksum = checksum;
    return 1;
}

static int display_blit_framebuffer_frame(const unsigned int *pixels, unsigned int width, unsigned int height) {
    unsigned int target_width;
    unsigned int target_height;
    unsigned int bytes_per_pixel;
    unsigned int checksum = 2166136261u;

    target_width = live_fb.width < width ? live_fb.width : width;
    target_height = live_fb.height < height ? live_fb.height : height;
    bytes_per_pixel = (unsigned int)live_fb.bpp / 8u;

    for (unsigned int y = 0; y < target_height; ++y) {
        volatile uint8_t *dst = (volatile uint8_t *)(live_fb.addr + ((uintptr_t)y * live_fb.pitch));
        const unsigned int *src = pixels + ((uintptr_t)y * width);
        for (unsigned int x = 0; x < target_width; ++x) {
            uint32_t out = framebuffer_pixel_from_argb(src[x]);
            checksum ^= src[x];
            checksum *= 16777619u;
            for (unsigned int byte = 0; byte < bytes_per_pixel; ++byte) {
                dst[((uintptr_t)x * bytes_per_pixel) + byte] = (uint8_t)((out >> (byte * 8u)) & 0xFFu);
            }
        }
    }

    ++live_frame_count;
    live_last_checksum = checksum;
    return 1;
}

int display_blit_argb32_frame(const unsigned int *pixels, unsigned int width, unsigned int height) {
    if (pixels == 0 || width == 0u || height == 0u) {
        return 0;
    }

    if (live_fb.available) {
        return display_blit_framebuffer_frame(pixels, width, height);
    }

    if (live_surface_mode == LIVE_SURFACE_VGA_TEXT) {
        return display_blit_vga_text_frame(pixels, width, height);
    }

    return 0;
}

unsigned int display_live_frame_count(void) {
    return live_frame_count;
}

unsigned int display_live_last_checksum(void) {
    return live_last_checksum;
}

void display_smoke_test(void) {
    display_init();
    display_write_text("HERMES OS-DOOM DISPLAY", VGA_COLOR_LIGHT_GREEN_ON_BLACK, 0, 0);
    display_write_text("VGA TEXT MODE SMOKE", VGA_COLOR_LIGHT_GREY_ON_BLUE, 1, 0);

    serial_write("DISPLAY_CHECKSUM=");
    serial_write_hex32(display_checksum());
    serial_write("\n");
    serial_write("DISPLAY_OK\n");
}
