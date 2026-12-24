#!/bin/bash

# Get an updated config.sub and config.guess
cp $BUILD_PREFIX/share/gnuconfig/config.* . || true

if [[ "${target_platform}" == "emscripten-wasm64" ]]; then
    host="wasm64-unknown-emscripten"
elif [[ "${target_platform}" == "emscripten-wasm32" ]]; then
    host="wasm32-unknown-emscripten"
else
    echo "Unsupported target_platform: ${target_platform}" >&2
    exit 1
fi

emconfigure ./configure \
    CFLAGS="$CFLAGS -fPIC" \
    --prefix=$PREFIX \
    --with-gmp=$PREFIX \
    --with-mpfr=$PREFIX \
    --disable-dependency-tracking \
    --disable-shared \
    --host="${host}" \
    --disable-assembly \
    --disable-pthread

make -j${CPU_COUNT}
make install
