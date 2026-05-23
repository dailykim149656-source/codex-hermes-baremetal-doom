#include <stddef.h>

#include "freedoom_wad.h"
#include "w_file.h"
#include "z_zone.h"

typedef struct {
    wad_file_t wad;
} embedded_wad_file_t;

extern wad_file_class_t stdc_wad_file;

static wad_file_t *W_Embedded_OpenFile(char *path) {
    embedded_wad_file_t *result;
    (void)path;

    if (!freedoom_wad_init()) {
        return 0;
    }

    result = Z_Malloc(sizeof(*result), PU_STATIC, 0);
    result->wad.file_class = &stdc_wad_file;
    result->wad.mapped = 0;
    result->wad.length = (unsigned int)freedoom_wad_size();
    return &result->wad;
}

static void W_Embedded_CloseFile(wad_file_t *wad) {
    Z_Free(wad);
}

static size_t W_Embedded_Read(wad_file_t *wad, unsigned int offset, void *buffer, size_t buffer_len) {
    (void)wad;
    return freedoom_wad_read_at(offset, buffer, buffer_len) ? buffer_len : 0u;
}

wad_file_class_t stdc_wad_file = {
    W_Embedded_OpenFile,
    W_Embedded_CloseFile,
    W_Embedded_Read,
};
