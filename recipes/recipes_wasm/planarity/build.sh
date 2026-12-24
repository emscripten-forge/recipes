#!/usr/bin/env bash
set -euxo pipefail

if [[ "${target_platform}" == "emscripten-wasm64" ]]; then
    host="wasm64-unknown-emscripten"
elif [[ "${target_platform}" == "emscripten-wasm32" ]]; then
    host="wasm32-unknown-emscripten"
else
    echo "Unsupported target_platform: ${target_platform}" >&2
    exit 1
fi

emconfigure ./configure \
    --build=i686-pc-linux-gnu \
    --host="${host}" \
    --disable-shared \
    --enable-static \
    --prefix="${PREFIX}" \
    CFLAGS="${CFLAGS:-}" \
    CXXFLAGS="${CXXFLAGS:-}" \
    LDFLAGS="${LDFLAGS:-}"

emmake make -j8
emmake make install