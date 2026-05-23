#ifndef DOOM_PLATFORM_H
#define DOOM_PLATFORM_H

#include <stdint.h>

#ifndef DOOMGENERIC_RESX
#define DOOMGENERIC_RESX 320
#endif

#ifndef DOOMGENERIC_RESY
#define DOOMGENERIC_RESY 200
#endif

typedef uint32_t pixel_t;

extern pixel_t *DG_ScreenBuffer;

void DG_Init(void);
void DG_DrawFrame(void);
void DG_SleepMs(uint32_t ms);
uint32_t DG_GetTicksMs(void);
int DG_GetKey(int *pressed, unsigned char *key);
void DG_SetWindowTitle(const char *title);

#endif /* DOOM_PLATFORM_H */
