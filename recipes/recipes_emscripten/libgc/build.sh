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

CPPFLAGS="-I${PREFIX}/include" \
LDFLAGS="-L${PREFIX}/lib" \
CXXFLAGS="-std=c++11" \

emconfigure ./configure \
    --build=i686-pc-linux-gnu \
    --host="${host}" \
    --disable-shared \
    --enable-static \
    --disable-threads \
    --disable-emscripten-asyncify \
    --enable-cplusplus \
    --prefix="${PREFIX}"

emmake make -j8
emmake make install
