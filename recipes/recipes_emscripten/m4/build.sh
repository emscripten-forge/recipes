set -ex

# gnulib detects the host as i386 and uses x87 inline asm in fpucw.h, which wasm cannot assemble
sed -i 's/^#if (defined __i386__ || defined __x86_64__) && (defined __GNUC__ || defined __clang__)$/& \&\& !defined __EMSCRIPTEN__/' lib/fpucw.h

autoreconf -f
# emscripten's compat/sys/random.h (used by gnulib getrandom.c) lacks <stddef.h>
emconfigure ./configure \
    --prefix=${PREFIX} \
    --host=${HOST}  \
    ac_cv_have_decl_alarm=no \
    gl_cv_func_sleep_works=yes \
    gl_cv_func_pthread_sigmask_unblock_works=no \
    CPPFLAGS="-include stddef.h" \
    MAKEINFO=true
emmake make -j${CPU_COUNT}
emmake make install

# Copy .wasm file
cp ./src/m4.wasm $PREFIX/bin/
