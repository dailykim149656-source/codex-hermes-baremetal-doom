#ifndef RUNTIME_H
#define RUNTIME_H

#include <stddef.h>

void *memcpy(void *dst, const void *src, size_t n);
void *memset(void *dst, int value, size_t n);
int memcmp(const void *a, const void *b, size_t n);
size_t strlen(const char *s);

void memory_init(void *start, size_t size);
void *kmalloc(size_t size);
void kfree(void *ptr);
void runtime_smoke_test(void);

#endif /* RUNTIME_H */
