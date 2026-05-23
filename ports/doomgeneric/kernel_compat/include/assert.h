#ifndef DOOM_KERNEL_COMPAT_ASSERT_H
#define DOOM_KERNEL_COMPAT_ASSERT_H

#ifndef NDEBUG
void serial_write(const char *s);
void abort(void);

static inline void __doom_kernel_assert_write_uint(unsigned int value) {
    char digits[10];
    unsigned int count = 0;

    if (value == 0u) {
        serial_write("0");
        return;
    }

    while (value != 0u && count < (unsigned int)sizeof(digits)) {
        digits[count++] = (char)('0' + (value % 10u));
        value /= 10u;
    }

    while (count != 0u) {
        char out[2];
        out[0] = digits[--count];
        out[1] = '\0';
        serial_write(out);
    }
}

static inline void __doom_kernel_assert_fail(const char *expr, const char *file, unsigned int line) {
    serial_write("KERNEL_ASSERT_FAIL ");
    serial_write(file);
    serial_write(":");
    __doom_kernel_assert_write_uint(line);
    serial_write(" ");
    serial_write(expr);
    serial_write("\n");
    abort();
}

#define assert(expr) ((expr) ? (void)0 : __doom_kernel_assert_fail(#expr, __FILE__, (unsigned int)__LINE__))
#else
#define assert(expr) ((void)0)
#endif

#endif /* DOOM_KERNEL_COMPAT_ASSERT_H */
