#!/bin/bash

libtoolize -f -c -i
autoreconf -fi

emconfigure ./configure \
    CFLAGS="$CFLAGS -fPIC" \
    --prefix=$PREFIX \
    --with-gmp=$PREFIX \
    --with-mpfr=$PREFIX \
    --disable-dependency-tracking \
    --enable-shared \
    --host=wasm32-unknown-emscripten \
    --disable-assembly \
    --disable-pthread

cat config.log

make -j${CPU_COUNT} V=1
make install
