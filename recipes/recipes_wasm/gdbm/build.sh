#!/usr/bin/env bash
set -euxo pipefail

autoreconf -vfi

export CPPFLAGS="${CPPFLAGS:-} -I${PREFIX}/include"
export LDFLAGS="${LDFLAGS:-} -L${PREFIX}/lib"
export CXXFLAGS="${CXXFLAGS:-} -std=c++11"
export CFLAGS="${CFLAGS:-} -Wno-implicit-function-declaration"

if [[ "${target_platform}" == "emscripten-wasm64" ]]; then
    host="wasm64-unknown-emscripten"
elif [[ "${target_platform}" == "emscripten-wasm32" ]]; then
    host="wasm32-unknown-emscripten"
else
    echo "Unsupported target_platform: ${target_platform}" >&2
    exit 1
fi

emconfigure ./configure \
    ${CONFIGURE_ARGS:-} \
    --prefix="${PREFIX}" \
    --build=$(./build-aux/config.guess) \
    --host="${host}" \
    --disable-shared \
    --enable-static \
    --enable-libgdbm-compat \
    --disable-dependency-tracking \
    --disable-nls

emmake make -j${CPU_COUNT:-1}

emmake make install

shopt -s nullglob
for wasm_file in *.wasm src/*.wasm tools/*.wasm; do
    if [ -f "$wasm_file" ]; then
        cp "$wasm_file" "${PREFIX}/bin/"
    fi
done
shopt -u nullglob

rm "${PREFIX}/bin/a.wasm"
