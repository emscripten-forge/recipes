#!/bin/bash
# Get an updated config.sub and config.guess
cp $BUILD_PREFIX/share/libtool/build-aux/config.* ./conftools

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
