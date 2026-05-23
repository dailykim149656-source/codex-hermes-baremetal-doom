#ifndef DOOM_KERNEL_COMPAT_UNISTD_H
#define DOOM_KERNEL_COMPAT_UNISTD_H

#include <stddef.h>

#define F_OK 0
#define R_OK 4
#define W_OK 2

int access(const char *path, int mode);
int close(int fd);
int read(int fd, void *buf, unsigned int count);
int unlink(const char *path);
int write(int fd, const void *buf, unsigned int count);

#endif /* DOOM_KERNEL_COMPAT_UNISTD_H */
