#!/bin/bash

libtoolize -f -c -i
autoreconf -fi

if [[ "${target_platform}" == "emscripten-wasm64" ]]; then
    host=wasm64-unknown-emscripten
else
    host=wasm32-unknown-emscripten
fi

emconfigure ./configure \
    CFLAGS="$CFLAGS -fPIC" \
    --prefix=$PREFIX \
    --with-gmp-include=$PREFIX/include \
    --with-mpfr-include=$PREFIX/include \
    --disable-dependency-tracking \
    --enable-shared \
    --enable-static \
    --host=$host \
    --disable-assembly \
    --disable-pthread

make -j${CPU_COUNT}
make install
