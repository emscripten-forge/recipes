#!/bin/bash

libtoolize -f -c -i
autoreconf -fi

emconfigure ./configure \
    CFLAGS="$CFLAGS -fPIC" \
    --prefix=$PREFIX \
    --with-gmp-include=$PREFIX/include \
    --with-mpfr-include=$PREFIX/include \
    --disable-dependency-tracking \
    --enable-shared \
    --enable-static \
    --host="${HOST}" \
    --disable-assembly \
    --disable-pthread

make -j${CPU_COUNT}
make install
