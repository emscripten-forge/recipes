#!/bin/bash

# Regenerate configure with the emscripten shared-library support from the
# patched libtool.m4 installed by the libtool recipe.
autoreconf -fi

export CFLAGS="-fPIC"

emconfigure ./configure --prefix=$PREFIX \
            --host="${HOST}" \
            --enable-static \
            --enable-shared \
            --without-examples \
            --without-tests

make -j${CPU_COUNT}

make install

cp ./xmlwf/xmlwf.wasm $PREFIX/bin/
