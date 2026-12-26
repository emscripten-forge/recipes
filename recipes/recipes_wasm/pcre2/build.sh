#!/bin/bash

export CFLAGS="$CFLAGS -fPIC -fwasm-exceptions -I$PREFIX/include"
export LDFLAGS="$LDFLAGS -fwasm-exceptions -L$PREFIX/lib"
export AM_LDFLAGS="-static" # for executables

./autogen.sh

emconfigure ./configure \
    --prefix=$PREFIX \
    --host="$HOST" \
    --enable-shared \
    --enable-pcre2-16 \
    --enable-pcre2-32 || cat config.log

make -j${CPU_COUNT}
make install

# Install wasm files as well
cp ./pcre2*.wasm $PREFIX/bin

rm $PREFIX/lib/*.la