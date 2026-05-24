#include <ctype.h>
#include <errno.h>
#include <math.h>
#include <stdarg.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <sys/stat.h>

#include "freedoom_wad.h"
#include "embedded_file.h"
#include "runtime.h"
#include "serial.h"

#define LIBC_HEAP_SIZE (16u * 1024u * 1024u)
#define LIBC_HEAP_ALIGN 8u
#define FILE_KIND_STDIN 0
#define FILE_KIND_STDOUT 1
#define FILE_KIND_STDERR 2
#define FILE_KIND_WAD 3
#define FILE_KIND_SINK 4
#define FILE_KIND_EMBEDDED 5

struct DoomKernelCompatFile {
    int kind;
    size_t offset;
    unsigned int embedded_id;
};

typedef struct AllocationHeader {
    size_t size;
} AllocationHeader;

static unsigned char libc_heap[LIBC_HEAP_SIZE];
static size_t libc_heap_next;
static struct DoomKernelCompatFile stdin_file = {FILE_KIND_STDIN, 0, 0};
static struct DoomKernelCompatFile stdout_file = {FILE_KIND_STDOUT, 0, 0};
static struct DoomKernelCompatFile stderr_file = {FILE_KIND_STDERR, 0, 0};
static struct DoomKernelCompatFile wad_file = {FILE_KIND_WAD, 0, 0};
static struct DoomKernelCompatFile sink_file = {FILE_KIND_SINK, 0, 0};
static struct DoomKernelCompatFile embedded_file = {FILE_KIND_EMBEDDED, 0, 0};

int errno;
FILE *stdin = &stdin_file;
FILE *stdout = &stdout_file;
FILE *stderr = &stderr_file;

static size_t align_up_size(size_t value, size_t alignment) {
    return (value + alignment - 1u) & ~(alignment - 1u);
}

static int path_is_wad(const char *path) {
    size_t length;

    if (path == 0) {
        return 0;
    }

    length = strlen(path);
    return length >= 4u && strcasecmp(path + length - 4u, ".wad") == 0;
}

void *malloc(size_t size) {
    size_t total;
    AllocationHeader *header;

    if (size == 0u) {
        return 0;
    }

    total = align_up_size(sizeof(AllocationHeader) + size, LIBC_HEAP_ALIGN);
    if (total < size || LIBC_HEAP_SIZE - libc_heap_next < total) {
        errno = ENOMEM;
        return 0;
    }

    header = (AllocationHeader *)(libc_heap + libc_heap_next);
    header->size = size;
    libc_heap_next += total;
    return (void *)(header + 1);
}

void *calloc(size_t nmemb, size_t size) {
    size_t total = nmemb * size;
    void *ptr;

    if (size != 0u && total / size != nmemb) {
        errno = ENOMEM;
        return 0;
    }

    ptr = malloc(total);
    if (ptr != 0) {
        memset(ptr, 0, total);
    }
    return ptr;
}

void *realloc(void *ptr, size_t size) {
    AllocationHeader *old_header;
    void *new_ptr;
    size_t copy_size;

    if (ptr == 0) {
        return malloc(size);
    }
    if (size == 0u) {
        return 0;
    }

    old_header = ((AllocationHeader *)ptr) - 1;
    new_ptr = malloc(size);
    if (new_ptr == 0) {
        return 0;
    }

    copy_size = old_header->size < size ? old_header->size : size;
    memcpy(new_ptr, ptr, copy_size);
    return new_ptr;
}

void free(void *ptr) {
    (void)ptr;
}

void *memmove(void *dest, const void *src, size_t n) {
    unsigned char *d = (unsigned char *)dest;
    const unsigned char *s = (const unsigned char *)src;

    if (d == s || n == 0u) {
        return dest;
    }

    if (d < s) {
        for (size_t i = 0; i < n; ++i) {
            d[i] = s[i];
        }
    } else {
        for (size_t i = n; i > 0u; --i) {
            d[i - 1u] = s[i - 1u];
        }
    }
    return dest;
}

void *memchr(const void *s, int c, size_t n) {
    const unsigned char *bytes = (const unsigned char *)s;
    for (size_t i = 0; i < n; ++i) {
        if (bytes[i] == (unsigned char)c) {
            return (void *)(bytes + i);
        }
    }
    return 0;
}

char *strcpy(char *dest, const char *src) {
    char *out = dest;
    while ((*out++ = *src++) != '\0') {
    }
    return dest;
}

char *strncpy(char *dest, const char *src, size_t n) {
    size_t i = 0;
    while (i < n && src[i] != '\0') {
        dest[i] = src[i];
        ++i;
    }
    while (i < n) {
        dest[i++] = '\0';
    }
    return dest;
}

int strcmp(const char *s1, const char *s2) {
    while (*s1 != '\0' && *s1 == *s2) {
        ++s1;
        ++s2;
    }
    return (unsigned char)*s1 - (unsigned char)*s2;
}

int strncmp(const char *s1, const char *s2, size_t n) {
    for (size_t i = 0; i < n; ++i) {
        if (s1[i] != s2[i] || s1[i] == '\0') {
            return (unsigned char)s1[i] - (unsigned char)s2[i];
        }
    }
    return 0;
}

int strcasecmp(const char *s1, const char *s2) {
    while (*s1 != '\0' && tolower((unsigned char)*s1) == tolower((unsigned char)*s2)) {
        ++s1;
        ++s2;
    }
    return tolower((unsigned char)*s1) - tolower((unsigned char)*s2);
}

int strncasecmp(const char *s1, const char *s2, unsigned int n) {
    for (unsigned int i = 0; i < n; ++i) {
        int c1 = tolower((unsigned char)s1[i]);
        int c2 = tolower((unsigned char)s2[i]);
        if (c1 != c2 || c1 == '\0') {
            return c1 - c2;
        }
    }
    return 0;
}

char *strcat(char *dest, const char *src) {
    strcpy(dest + strlen(dest), src);
    return dest;
}

char *strncat(char *dest, const char *src, size_t n) {
    size_t offset = strlen(dest);
    size_t i = 0;
    while (i < n && src[i] != '\0') {
        dest[offset + i] = src[i];
        ++i;
    }
    dest[offset + i] = '\0';
    return dest;
}

char *strchr(const char *s, int c) {
    while (*s != '\0') {
        if (*s == (char)c) {
            return (char *)s;
        }
        ++s;
    }
    return c == '\0' ? (char *)s : 0;
}

char *strrchr(const char *s, int c) {
    const char *last = 0;
    do {
        if (*s == (char)c) {
            last = s;
        }
    } while (*s++ != '\0');
    return (char *)last;
}

char *strstr(const char *haystack, const char *needle) {
    size_t needle_len = strlen(needle);
    if (needle_len == 0u) {
        return (char *)haystack;
    }

    for (; *haystack != '\0'; ++haystack) {
        if (strncmp(haystack, needle, needle_len) == 0) {
            return (char *)haystack;
        }
    }
    return 0;
}

char *strdup(const char *s) {
    size_t size = strlen(s) + 1u;
    char *copy = malloc(size);
    if (copy != 0) {
        memcpy(copy, s, size);
    }
    return copy;
}

char *strerror(int errnum) {
    (void)errnum;
    return "kernel errno";
}

int abs(int value) {
    return value < 0 ? -value : value;
}

static unsigned long long udivmod64(unsigned long long numerator, unsigned long long denominator, unsigned long long *remainder) {
    unsigned long long quotient = 0u;
    unsigned long long rem = 0u;

    if (denominator == 0u) {
        if (remainder != 0) {
            *remainder = 0u;
        }
        return 0u;
    }

    for (int bit = 63; bit >= 0; --bit) {
        rem = (rem << 1u) | ((numerator >> (unsigned int)bit) & 1u);
        if (rem >= denominator) {
            rem -= denominator;
            quotient |= 1ull << (unsigned int)bit;
        }
    }

    if (remainder != 0) {
        *remainder = rem;
    }
    return quotient;
}

long long __divdi3(long long numerator, long long denominator) {
    int negative = 0;
    unsigned long long lhs;
    unsigned long long rhs;
    unsigned long long quotient;

    if (numerator < 0) {
        negative = !negative;
        lhs = (unsigned long long)(-numerator);
    } else {
        lhs = (unsigned long long)numerator;
    }

    if (denominator < 0) {
        negative = !negative;
        rhs = (unsigned long long)(-denominator);
    } else {
        rhs = (unsigned long long)denominator;
    }

    quotient = udivmod64(lhs, rhs, 0);
    return negative ? -(long long)quotient : (long long)quotient;
}

double fabs(double x) {
    return x < 0.0 ? -x : x;
}

static unsigned long parse_unsigned(const char *str, char **endptr, int base) {
    unsigned long value = 0;
    const char *p = str;

    while (isspace((unsigned char)*p)) {
        ++p;
    }

    if (base == 0) {
        if (p[0] == '0' && (p[1] == 'x' || p[1] == 'X')) {
            base = 16;
            p += 2;
        } else if (p[0] == '0') {
            base = 8;
        } else {
            base = 10;
        }
    }

    while (*p != '\0') {
        int digit;
        if (*p >= '0' && *p <= '9') {
            digit = *p - '0';
        } else if (*p >= 'a' && *p <= 'f') {
            digit = *p - 'a' + 10;
        } else if (*p >= 'A' && *p <= 'F') {
            digit = *p - 'A' + 10;
        } else {
            break;
        }

        if (digit >= base) {
            break;
        }
        value = (value * (unsigned long)base) + (unsigned long)digit;
        ++p;
    }

    if (endptr != 0) {
        *endptr = (char *)p;
    }
    return value;
}

long strtol(const char *nptr, char **endptr, int base) {
    const char *p = nptr;
    int negative = 0;

    while (isspace((unsigned char)*p)) {
        ++p;
    }
    if (*p == '-') {
        negative = 1;
        ++p;
    } else if (*p == '+') {
        ++p;
    }

    long value = (long)parse_unsigned(p, endptr, base);
    return negative ? -value : value;
}

unsigned long strtoul(const char *nptr, char **endptr, int base) {
    return parse_unsigned(nptr, endptr, base);
}

int atoi(const char *str) {
    return (int)strtol(str, 0, 10);
}

long atol(const char *str) {
    return strtol(str, 0, 10);
}

double atof(const char *str) {
    return (double)strtol(str, 0, 10);
}

int rand(void) {
    static unsigned int seed = 1u;
    seed = seed * 1103515245u + 12345u;
    return (int)((seed >> 16u) & RAND_MAX);
}

char *getenv(const char *name) {
    (void)name;
    return 0;
}

void qsort(void *base, size_t nmemb, size_t size, __doom_kernel_compar_fn_t compar) {
    unsigned char *bytes = (unsigned char *)base;
    unsigned char tmp[64];

    if (size > sizeof(tmp)) {
        return;
    }

    for (size_t i = 0; i < nmemb; ++i) {
        for (size_t j = i + 1u; j < nmemb; ++j) {
            unsigned char *a = bytes + (i * size);
            unsigned char *b = bytes + (j * size);
            if (compar(a, b) > 0) {
                memcpy(tmp, a, size);
                memcpy(a, b, size);
                memcpy(b, tmp, size);
            }
        }
    }
}

static void append_char(char **out, size_t *remaining, int *count, char c) {
    if (*remaining > 1u) {
        **out = c;
        ++(*out);
        --(*remaining);
    }
    ++(*count);
}

static void append_string(char **out, size_t *remaining, int *count, const char *s, int precision) {
    int written = 0;
    if (s == 0) {
        s = "(null)";
    }
    while (*s != '\0' && (precision < 0 || written < precision)) {
        append_char(out, remaining, count, *s++);
        ++written;
    }
}

static void append_unsigned(char **out, size_t *remaining, int *count, unsigned long value, unsigned int base, int uppercase, int width, int pad_zero) {
    char digits[] = "0123456789abcdef";
    char buffer[32];
    int length = 0;

    if (uppercase) {
        digits[10] = 'A';
        digits[11] = 'B';
        digits[12] = 'C';
        digits[13] = 'D';
        digits[14] = 'E';
        digits[15] = 'F';
    }

    do {
        buffer[length++] = digits[value % base];
        value /= base;
    } while (value != 0u && length < (int)sizeof(buffer));

    while (length < width) {
        append_char(out, remaining, count, pad_zero ? '0' : ' ');
        --width;
    }

    while (length > 0) {
        append_char(out, remaining, count, buffer[--length]);
    }
}

int vsnprintf(char *str, size_t size, const char *format, va_list ap) {
    char *out = str;
    size_t remaining = size;
    int count = 0;

    while (*format != '\0') {
        int width = 0;
        int precision = -1;
        int pad_zero = 0;
        int long_modifier = 0;

        if (*format != '%') {
            append_char(&out, &remaining, &count, *format++);
            continue;
        }

        ++format;
        if (*format == '%') {
            append_char(&out, &remaining, &count, *format++);
            continue;
        }

        if (*format == '0') {
            pad_zero = 1;
            ++format;
        }

        while (isdigit((unsigned char)*format)) {
            width = (width * 10) + (*format - '0');
            ++format;
        }

        if (*format == '.') {
            precision = 0;
            ++format;
            while (isdigit((unsigned char)*format)) {
                precision = (precision * 10) + (*format - '0');
                ++format;
            }
        }

        if (*format == 'l') {
            long_modifier = 1;
            ++format;
        }

        switch (*format++) {
        case 'c':
            append_char(&out, &remaining, &count, (char)va_arg(ap, int));
            break;
        case 's':
            append_string(&out, &remaining, &count, va_arg(ap, const char *), precision);
            break;
        case 'd':
        case 'i': {
            long value = long_modifier ? va_arg(ap, long) : va_arg(ap, int);
            int number_width = precision >= 0 ? precision : width;
            int number_pad_zero = precision >= 0 ? 1 : pad_zero;
            if (value < 0) {
                append_char(&out, &remaining, &count, '-');
                value = -value;
            }
            append_unsigned(&out, &remaining, &count, (unsigned long)value, 10u, 0, number_width, number_pad_zero);
            break;
        }
        case 'u': {
            unsigned long value = long_modifier ? va_arg(ap, unsigned long) : va_arg(ap, unsigned int);
            int number_width = precision >= 0 ? precision : width;
            int number_pad_zero = precision >= 0 ? 1 : pad_zero;
            append_unsigned(&out, &remaining, &count, value, 10u, 0, number_width, number_pad_zero);
            break;
        }
        case 'x':
        case 'X': {
            unsigned long value = long_modifier ? va_arg(ap, unsigned long) : va_arg(ap, unsigned int);
            int number_width = precision >= 0 ? precision : width;
            int number_pad_zero = precision >= 0 ? 1 : pad_zero;
            append_unsigned(&out, &remaining, &count, value, 16u, format[-1] == 'X', number_width, number_pad_zero);
            break;
        }
        case 'p':
            append_string(&out, &remaining, &count, "0x", -1);
            append_unsigned(&out, &remaining, &count, (uintptr_t)va_arg(ap, void *), 16u, 0, 0, 0);
            break;
        default:
            append_string(&out, &remaining, &count, "%?", -1);
            break;
        }
    }

    if (size > 0u) {
        *out = '\0';
    }
    return count;
}

int snprintf(char *str, size_t size, const char *format, ...) {
    int result;
    va_list ap;
    va_start(ap, format);
    result = vsnprintf(str, size, format, ap);
    va_end(ap);
    return result;
}

int sprintf(char *str, const char *format, ...) {
    int result;
    va_list ap;
    va_start(ap, format);
    result = vsnprintf(str, (size_t)-1, format, ap);
    va_end(ap);
    return result;
}

int vsprintf(char *str, const char *format, va_list ap) {
    return vsnprintf(str, (size_t)-1, format, ap);
}

int vfprintf(FILE *stream, const char *format, va_list ap) {
    char buffer[512];
    int result = vsnprintf(buffer, sizeof(buffer), format, ap);
    (void)stream;
    serial_write(buffer);
    return result;
}

int fprintf(FILE *stream, const char *format, ...) {
    int result;
    va_list ap;
    va_start(ap, format);
    result = vfprintf(stream, format, ap);
    va_end(ap);
    return result;
}

int printf(const char *format, ...) {
    int result;
    va_list ap;
    va_start(ap, format);
    result = vfprintf(stdout, format, ap);
    va_end(ap);
    return result;
}

int putchar(int c) {
    char text[2] = {(char)c, '\0'};
    serial_write(text);
    return c;
}

int puts(const char *str) {
    serial_write(str);
    serial_write("\n");
    return 0;
}

int sscanf(const char *str, const char *format, ...) {
    int base = 10;
    int *out;
    va_list ap;

    if (strstr(format, "%x") != 0 || strstr(format, "%X") != 0) {
        base = 16;
    } else if (strstr(format, "%o") != 0) {
        base = 8;
    }

    va_start(ap, format);
    out = va_arg(ap, int *);
    *out = (int)strtol(str, 0, base);
    va_end(ap);
    return 1;
}

FILE *fopen(const char *path, const char *mode) {
    KernelEmbeddedFileOpen embedded_open;

    if (mode != 0 && strchr(mode, 'r') != 0 && path_is_wad(path) && freedoom_wad_init()) {
        wad_file.offset = 0u;
        wad_file.embedded_id = 0u;
        return &wad_file;
    }

    if (kernel_embedded_file_open(path, mode, &embedded_open)) {
        embedded_file.offset = embedded_open.offset;
        embedded_file.embedded_id = embedded_open.id;
        return &embedded_file;
    }

    if (mode != 0 && (strchr(mode, 'w') != 0 || strchr(mode, 'a') != 0)) {
        sink_file.offset = 0u;
        sink_file.embedded_id = 0u;
        return &sink_file;
    }

    errno = ENOENT;
    return 0;
}

int fclose(FILE *stream) {
    (void)stream;
    return 0;
}

int fflush(FILE *stream) {
    (void)stream;
    return 0;
}

int fseek(FILE *stream, long offset, int whence) {
    size_t base = 0u;
    size_t new_offset;
    if (stream == 0) {
        errno = EBADF;
        return -1;
    }

    if (whence == SEEK_SET) {
        base = 0u;
    } else if (stream->kind == FILE_KIND_WAD && whence == SEEK_END) {
        base = freedoom_wad_size();
    } else if (stream->kind == FILE_KIND_EMBEDDED && whence == SEEK_END) {
        base = kernel_embedded_file_size(stream->embedded_id);
    } else if (whence == SEEK_CUR) {
        base = stream->offset;
    } else {
        errno = EINVAL;
        return -1;
    }

    if (offset < 0) {
        size_t magnitude = (size_t)(-(offset + 1L)) + 1u;
        if (magnitude > base) {
            errno = EINVAL;
            return -1;
        }
        new_offset = base - magnitude;
    } else {
        size_t add = (size_t)offset;
        if (add > ((size_t)-1) - base) {
            errno = EOVERFLOW;
            return -1;
        }
        new_offset = base + add;
    }

    if (stream->kind == FILE_KIND_WAD && new_offset > freedoom_wad_size()) {
        errno = EINVAL;
        return -1;
    }
    if (stream->kind == FILE_KIND_EMBEDDED && new_offset > kernel_embedded_file_size(stream->embedded_id)) {
        errno = EINVAL;
        return -1;
    }

    stream->offset = new_offset;
    return 0;
}

long ftell(FILE *stream) {
    if (stream == 0) {
        errno = EBADF;
        return -1;
    }
    return (long)stream->offset;
}

size_t fread(void *ptr, size_t size, size_t count, FILE *stream) {
    size_t bytes;
    if (stream == 0 || ptr == 0 || size == 0u) {
        return 0u;
    }

    if (count != 0u && size > ((size_t)-1) / count) {
        errno = EOVERFLOW;
        return 0u;
    }
    bytes = size * count;

    if (stream->kind == FILE_KIND_EMBEDDED) {
        size_t read_bytes = kernel_embedded_file_read(stream->embedded_id, stream->offset, ptr, bytes);
        stream->offset += read_bytes;
        return read_bytes / size;
    }

    if (stream->kind != FILE_KIND_WAD || stream->offset > (size_t)UINT32_MAX ||
        bytes > ((size_t)-1) - stream->offset ||
        !freedoom_wad_read_at((uint32_t)stream->offset, ptr, bytes)) {
        return 0u;
    }

    stream->offset += bytes;
    return count;
}

size_t fwrite(const void *ptr, size_t size, size_t count, FILE *stream) {
    (void)ptr;
    size_t bytes;
    if (stream == 0) {
        errno = EBADF;
        return 0u;
    }
    if (count != 0u && size > ((size_t)-1) / count) {
        errno = EOVERFLOW;
        return 0u;
    }
    bytes = size * count;
    if (bytes > ((size_t)-1) - stream->offset) {
        errno = EOVERFLOW;
        return 0u;
    }
    if (stream->kind == FILE_KIND_EMBEDDED) {
        if (!kernel_embedded_file_write(stream->embedded_id, stream->offset, ptr, bytes, 0)) {
            errno = ENOSPC;
            return 0u;
        }
        stream->offset += bytes;
        return count;
    }
    stream->offset += bytes;
    return count;
}

int fgetc(FILE *stream) {
    unsigned char c;
    return fread(&c, 1u, 1u, stream) == 1u ? (int)c : EOF;
}

char *fgets(char *str, int size, FILE *stream) {
    (void)str;
    (void)size;
    (void)stream;
    return 0;
}

int remove(const char *path) {
    (void)path;
    errno = ENOSYS;
    return -1;
}

int rename(const char *old_path, const char *new_path) {
    (void)old_path;
    (void)new_path;
    errno = ENOSYS;
    return -1;
}

int mkdir(const char *path, mode_t mode) {
    (void)path;
    (void)mode;
    errno = ENOSYS;
    return -1;
}

int stat(const char *path, struct stat *buf) {
    if (kernel_embedded_file_exists(path)) {
        KernelEmbeddedFileOpen embedded_open;
        size_t size = 0u;

        if (kernel_embedded_file_open(path, "rb", &embedded_open)) {
            size = embedded_open.size;
        }
        if (buf != 0) {
            buf->st_mode = S_IFREG;
            buf->st_size = (unsigned int)size;
        }
        return 0;
    }

    if (path_is_wad(path) && freedoom_wad_init()) {
        if (buf != 0) {
            buf->st_mode = S_IFREG;
            buf->st_size = (unsigned int)freedoom_wad_size();
        }
        return 0;
    }
    errno = ENOENT;
    return -1;
}

int access(const char *path, int mode) {
    (void)mode;
    if (kernel_embedded_file_exists(path)) {
        return 0;
    }
    return path_is_wad(path) && freedoom_wad_init() ? 0 : -1;
}

int close(int fd) {
    (void)fd;
    return 0;
}

int read(int fd, void *buf, unsigned int count) {
    (void)fd;
    (void)buf;
    (void)count;
    return -1;
}

int write(int fd, const void *buf, unsigned int count) {
    (void)fd;
    (void)buf;
    return (int)count;
}

int unlink(const char *path) {
    (void)path;
    errno = ENOSYS;
    return -1;
}

int system(const char *command) {
    (void)command;
    return -1;
}

void abort(void) {
    serial_write("KERNEL_ABORT\n");
    for (;;) {
        __asm__ volatile ("hlt");
    }
}

void exit(int status) {
    serial_write("KERNEL_EXIT_STATUS=");
    serial_write_hex32((unsigned int)status);
    serial_write("\n");
    for (;;) {
        __asm__ volatile ("hlt");
    }
}
