#ifndef DOOM_PORT_H
#define DOOM_PORT_H

#include <stddef.h>
#include <stdint.h>

#define DOOM_PORT_RESX 320u
#define DOOM_PORT_RESY 200u

typedef struct DoomHostConfig {
    const char *iwad_path;
    int sound_enabled;
} DoomHostConfig;

typedef struct DoomInitResult {
    int ok;
    const char *message;
} DoomInitResult;

void doom_os_init(void);
void doom_os_draw_frame(const uint32_t *pixels, size_t pixel_count);
uint32_t doom_os_get_ticks_ms(void);
void doom_os_sleep_ms(uint32_t ms);
int doom_os_get_key(int *pressed, unsigned char *doom_key);
uint32_t doom_os_last_frame_checksum(void);
uint32_t doom_os_frame_count(void);
uint32_t doom_os_key_event_count(void);
uint32_t doom_os_last_key(void);
uint32_t doom_os_live_display_frame_count(void);
uint32_t doom_os_live_display_last_checksum(void);
void doom_os_request_frame_dump(void);
int doom_os_frame_dump_written(void);

int doom_wad_is_allowed_path(const char *path);
DoomInitResult doom_host_init(const DoomHostConfig *config);

#endif /* DOOM_PORT_H */
