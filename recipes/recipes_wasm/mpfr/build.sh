#!/bin/bash

# Regenerate configure with the emscripten shared-library support from the
# patched libtool.m4 installed by the libtool recipe.
libtoolize -f -c -i
autoreconf -fi

# autoreconf installs texinfo.tex, which makes the prebuilt mpfr.info look
# stale; keep the shipped documentation instead of requiring makeinfo.
touch doc/mpfr.info

if [[ "${target_platform}" == "emscripten-wasm64" ]]; then
    host=wasm64-unknown-emscripten
else
    host=wasm32-unknown-emscripten
fi

emconfigure ./configure \
    CFLAGS="$CFLAGS -fPIC" \
    --prefix=$PREFIX \
    --with-gmp=$PREFIX \
    --host=$host \
    --enable-shared \
    --enable-static

make -j${CPU_COUNT}
make install
