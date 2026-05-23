#include "doom_port.h"

static int has_suffix_case_sensitive(const char *text, const char *suffix) {
    size_t text_len = 0;
    size_t suffix_len = 0;

    while (text[text_len] != '\0') {
        ++text_len;
    }
    while (suffix[suffix_len] != '\0') {
        ++suffix_len;
    }

    if (text_len < suffix_len) {
        return 0;
    }

    for (size_t i = 0; i < suffix_len; ++i) {
        if (text[text_len - suffix_len + i] != suffix[i]) {
            return 0;
        }
    }
    return 1;
}

int doom_wad_is_allowed_path(const char *path) {
    if (path == 0 || path[0] == '\0') {
        return 0;
    }

    if (has_suffix_case_sensitive(path, "freedoom1.wad")) {
        return 1;
    }
    if (has_suffix_case_sensitive(path, "freedoom2.wad")) {
        return 1;
    }
    if (has_suffix_case_sensitive(path, "generated-test.wad")) {
        return 1;
    }

    return 0;
}

DoomInitResult doom_host_init(const DoomHostConfig *config) {
    if (config == 0) {
        return (DoomInitResult){0, "missing config"};
    }
    if (config->sound_enabled != 0) {
        return (DoomInitResult){0, "sound must be disabled for current port"};
    }
    if (!doom_wad_is_allowed_path(config->iwad_path)) {
        return (DoomInitResult){0, "only Freedoom or generated test WAD paths are allowed"};
    }

    doom_os_init();
    return (DoomInitResult){1, "DOOM_INIT_OK"};
}
