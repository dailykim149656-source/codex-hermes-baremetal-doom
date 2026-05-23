#include "doom_port.h"

#include <stdio.h>

int main(void) {
    const DoomHostConfig config = {
        .iwad_path = "generated-test.wad",
        .sound_enabled = 0,
    };

    const DoomInitResult result = doom_host_init(&config);
    if (!result.ok) {
        fprintf(stderr, "DOOM_INIT_FAIL: %s\n", result.message);
        return 1;
    }

    printf("%s\n", result.message);
    return 0;
}
