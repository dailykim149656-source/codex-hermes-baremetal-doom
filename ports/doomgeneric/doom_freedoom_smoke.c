#include "doomgeneric.h"

#include <stdio.h>

void doomgeneric_Create(int argc, char **argv);
void doomgeneric_Tick(void);

int main(int argc, char **argv) {
    printf("FREEDOOM_HOST_START\n");
    doomgeneric_Create(argc, argv);
    for (;;) {
        doomgeneric_Tick();
    }
}
