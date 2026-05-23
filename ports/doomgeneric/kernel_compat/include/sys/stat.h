#ifndef DOOM_KERNEL_COMPAT_SYS_STAT_H
#define DOOM_KERNEL_COMPAT_SYS_STAT_H

typedef unsigned int mode_t;

struct stat {
    unsigned int st_mode;
    unsigned int st_size;
};

int mkdir(const char *path, mode_t mode);
int stat(const char *path, struct stat *buf);

#define S_IFDIR 0040000
#define S_IFREG 0100000
#define S_ISDIR(mode) (((mode) & S_IFDIR) == S_IFDIR)
#define S_ISREG(mode) (((mode) & S_IFREG) == S_IFREG)

#endif /* DOOM_KERNEL_COMPAT_SYS_STAT_H */
