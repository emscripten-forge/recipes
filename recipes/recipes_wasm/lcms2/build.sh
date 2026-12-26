#!/bin/bash
set -ex

export CFLAGS="$CFLAGS -DCMS_NO_PTHREADS=1"

if [[ "${target_platform}" == "emscripten-wasm64" ]]; then
    host="wasm64-unknown-emscripten"
elif [[ "${target_platform}" == "emscripten-wasm32" ]]; then
    host="wasm32-unknown-emscripten"
else
    echo "Unsupported target_platform: ${target_platform}" >&2
    exit 1
fi

emconfigure ./configure \
    --prefix=$PREFIX \
    --host="${host}" \
    --disable-shared \
    --enable-static \
    --without-threads \
    --with-tiff=$PREFIX \
    --with-jpeg=$PREFIX

emmake make -j${CPU_COUNT}
emmake make install
