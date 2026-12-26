#!/usr/bin/env bash
set -euxo pipefail

./autogen.sh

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
CXXFLAGS="-std=gnu++17" \
emconfigure ./configure \
    --host="${host}" \
    --with-tbb=no \
    --with-gtest=no \
    --disable-shared \
    --enable-static \
    --prefix="${PREFIX}" \
    MEMTAILOR_CFLAGS="-I${PREFIX}/include" \
    MEMTAILOR_LIBS="-L${PREFIX}/lib -lmemtailor" \
    MATHIC_CFLAGS="-I${PREFIX}/include" \
    MATHIC_LIBS="-L${PREFIX}/lib -lmathic"

emmake make -j8
emmake make install

cp mgb.wasm "${PREFIX}/bin/"
