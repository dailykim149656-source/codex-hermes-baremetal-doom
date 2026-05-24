#include "display.h"
#include "multiboot.h"
#include "serial.h"

#include <stdint.h>

#define VGA_WIDTH 80u
#define VGA_HEIGHT 25u
#define VGA_MEMORY ((volatile unsigned short *)0xB8000u)
#define VGA_GRAPHICS_WIDTH 320u
#define VGA_GRAPHICS_HEIGHT 200u
#define VGA_GRAPHICS_MEMORY ((volatile uint8_t *)0xA0000u)
#define VGA_COLOR_LIGHT_GREY_ON_BLUE 0x1Fu
#define VGA_COLOR_LIGHT_GREEN_ON_BLACK 0x0Au
#define LIVE_SURFACE_NONE 0u
#define LIVE_SURFACE_FRAMEBUFFER 1u
#define LIVE_SURFACE_VGA_TEXT 2u
#define LIVE_SURFACE_VGA_GRAPHICS 3u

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

static inline void outb(unsigned short port, unsigned char value) {
    __asm__ volatile ("outb %0, %1" : : "a"(value), "Nd"(port));
}

static inline unsigned char inb(unsigned short port) {
    unsigned char value;
    __asm__ volatile ("inb %1, %0" : "=a"(value) : "Nd"(port));
    return value;
}

static void vga_write_registers(const unsigned char *regs) {
    outb(0x3C2u, *regs++);

    for (unsigned int i = 0; i < 5u; ++i) {
        outb(0x3C4u, (unsigned char)i);
        outb(0x3C5u, *regs++);
    }

    outb(0x3D4u, 0x03u);
    outb(0x3D5u, (unsigned char)(inb(0x3D5u) | 0x80u));
    outb(0x3D4u, 0x11u);
    outb(0x3D5u, (unsigned char)(inb(0x3D5u) & ~0x80u));

    for (unsigned int i = 0; i < 25u; ++i) {
        outb(0x3D4u, (unsigned char)i);
        outb(0x3D5u, *regs++);
    }

    for (unsigned int i = 0; i < 9u; ++i) {
        outb(0x3CEu, (unsigned char)i);
        outb(0x3CFu, *regs++);
    }

    for (unsigned int i = 0; i < 21u; ++i) {
        (void)inb(0x3DAu);
        outb(0x3C0u, (unsigned char)i);
        outb(0x3C0u, *regs++);
    }

    (void)inb(0x3DAu);
    outb(0x3C0u, 0x20u);
}

static void vga_write_rgb332_palette(void) {
    outb(0x3C8u, 0u);
    for (unsigned int index = 0; index < 256u; ++index) {
        unsigned int red = ((index >> 5u) & 0x07u) * 255u / 7u;
        unsigned int green = ((index >> 2u) & 0x07u) * 255u / 7u;
        unsigned int blue = (index & 0x03u) * 255u / 3u;
        outb(0x3C9u, (unsigned char)(red >> 2u));
        outb(0x3C9u, (unsigned char)(green >> 2u));
        outb(0x3C9u, (unsigned char)(blue >> 2u));
    }
}

static void display_configure_vga_graphics_surface(void) {
    static const unsigned char mode_13h_registers[] = {
        0x63u,
        0x03u, 0x01u, 0x0Fu, 0x00u, 0x0Eu,
        0x5Fu, 0x4Fu, 0x50u, 0x82u, 0x54u, 0x80u, 0xBFu, 0x1Fu,
        0x00u, 0x41u, 0x00u, 0x00u, 0x00u, 0x00u, 0x00u, 0x00u,
        0x9Cu, 0x0Eu, 0x8Fu, 0x28u, 0x40u, 0x96u, 0xB9u, 0xA3u,
        0xFFu,
        0x00u, 0x00u, 0x00u, 0x00u, 0x00u, 0x40u, 0x05u, 0x0Fu,
        0xFFu,
        0x00u, 0x01u, 0x02u, 0x03u, 0x04u, 0x05u, 0x06u, 0x07u,
        0x08u, 0x09u, 0x0Au, 0x0Bu, 0x0Cu, 0x0Du, 0x0Eu, 0x0Fu,
        0x41u, 0x00u, 0x0Fu, 0x00u, 0x00u,
    };

    vga_write_registers(mode_13h_registers);
    vga_write_rgb332_palette();
    for (unsigned int i = 0; i < VGA_GRAPHICS_WIDTH * VGA_GRAPHICS_HEIGHT; ++i) {
        VGA_GRAPHICS_MEMORY[i] = 0u;
    }

    live_surface_mode = LIVE_SURFACE_VGA_GRAPHICS;
    serial_write("DISPLAY_LIVE_SURFACE=VGA_GRAPHICS\n");
    serial_write("DISPLAY_LIVE_SURFACE_WIDTH=0x00000140\n");
    serial_write("DISPLAY_LIVE_SURFACE_HEIGHT=0x000000C8\n");
    serial_write("DISPLAY_LIVE_SURFACE_OK\n");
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
        display_configure_vga_graphics_surface();
        return;
    }

    if ((info->framebuffer_addr >> 32u) != 0u) {
        serial_write("DISPLAY_FRAMEBUFFER_ADDR_HIGH_UNSUPPORTED\n");
        display_configure_vga_graphics_surface();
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
        display_configure_vga_graphics_surface();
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

static unsigned char vga_graphics_index_from_argb(uint32_t pixel) {
    unsigned int red = (pixel >> 16u) & 0xFFu;
    unsigned int green = (pixel >> 8u) & 0xFFu;
    unsigned int blue = pixel & 0xFFu;
    return (unsigned char)((red & 0xE0u) | ((green & 0xE0u) >> 3u) | (blue >> 6u));
}

static int display_blit_vga_graphics_frame(const unsigned int *pixels, unsigned int width, unsigned int height) {
    unsigned int checksum = 2166136261u;

    for (unsigned int y = 0; y < VGA_GRAPHICS_HEIGHT; ++y) {
        unsigned int src_y = (y * height) / VGA_GRAPHICS_HEIGHT;
        for (unsigned int x = 0; x < VGA_GRAPHICS_WIDTH; ++x) {
            unsigned int src_x = (x * width) / VGA_GRAPHICS_WIDTH;
            uint32_t pixel = pixels[((uintptr_t)src_y * width) + src_x];
            VGA_GRAPHICS_MEMORY[(y * VGA_GRAPHICS_WIDTH) + x] = vga_graphics_index_from_argb(pixel);
            checksum ^= pixel;
            checksum *= 16777619u;
        }
    }

    ++live_frame_count;
    live_last_checksum = checksum;
    return 1;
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

    if (live_surface_mode == LIVE_SURFACE_VGA_GRAPHICS) {
        return display_blit_vga_graphics_frame(pixels, width, height);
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
