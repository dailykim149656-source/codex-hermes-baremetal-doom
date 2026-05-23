#ifndef DOOM_KERNEL_COMPAT_STDLIB_H
#define DOOM_KERNEL_COMPAT_STDLIB_H

#include <stddef.h>

#ifndef NULL
#define NULL ((void *)0)
#endif

#define EXIT_SUCCESS 0
#define EXIT_FAILURE 1
#define RAND_MAX 32767

typedef int (*__doom_kernel_compar_fn_t)(const void *, const void *);

void abort(void);
int abs(int value);
double atof(const char *str);
int atoi(const char *str);
long atol(const char *str);
void *calloc(size_t nmemb, size_t size);
void exit(int status);
void free(void *ptr);
char *getenv(const char *name);
void *malloc(size_t size);
void qsort(void *base, size_t nmemb, size_t size, __doom_kernel_compar_fn_t compar);
int rand(void);
void *realloc(void *ptr, size_t size);
int system(const char *command);
long strtol(const char *nptr, char **endptr, int base);
unsigned long strtoul(const char *nptr, char **endptr, int base);

#endif /* DOOM_KERNEL_COMPAT_STDLIB_H */
