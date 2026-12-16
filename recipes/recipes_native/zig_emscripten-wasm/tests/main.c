#include <dlfcn.h>
#include <stdio.h>

#ifdef TEST_DYNAMIC
#define LOAD(name) name = dlsym(handle, #name)
static int (*zig_add)(int, int);
static void (*zig_log)(int);
static int (*zig_alloc_roundtrip)(void);
static int (*zig_c_roundtrip)(void);
#else
extern int zig_add(int, int);
extern void zig_log(int);
extern int zig_alloc_roundtrip(void);
extern int zig_c_roundtrip(void);
#endif

int main(void) {
#ifdef TEST_DYNAMIC
    void *handle = dlopen("/libzigtest.so", RTLD_NOW);
    if (!handle) {
        fprintf(stderr, "dlopen: %s\n", dlerror());
        return 1;
    }
    LOAD(zig_add);
    LOAD(zig_log);
    LOAD(zig_alloc_roundtrip);
    LOAD(zig_c_roundtrip);
#endif
    printf("zig_add=%d\n", zig_add(2, 40));
    zig_log(7);
    printf("zig_alloc_roundtrip=%d\n", zig_alloc_roundtrip());
    printf("zig_c_roundtrip=%d\n", zig_c_roundtrip());
    return 0;
}
