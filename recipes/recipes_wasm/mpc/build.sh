#!/bin/bash

# Regenerate configure with the emscripten shared-library support from the
# patched libtool.m4 installed by the libtool recipe.
libtoolize -f -c -i
autoreconf -fi

if [[ "${target_platform}" == "emscripten-wasm64" ]]; then
    host=wasm64-unknown-emscripten
else
    host=wasm32-unknown-emscripten
fi

emconfigure ./configure \
    CFLAGS="$CFLAGS -fPIC" \
    --with-gmp="${PREFIX}" \
    --with-mpfr="${PREFIX}" \
    --prefix=${PREFIX} \
    --host=$host \
    --enable-shared \
    --enable-static

emmake make -j${CPU_COUNT}
emmake make install
