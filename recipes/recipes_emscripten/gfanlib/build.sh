#!/usr/bin/env bash
set -euxo pipefail

# Satisfy the hardcoded '#include "cdd/... "' by symlinking locally
ln -s "${PREFIX}/include/cddlib" ./cdd

# Clang flags to forgive legacy C++ template and access rules
export CXXFLAGS="-std=c++11 -fdelayed-template-parsing"

export CPPFLAGS="-I${PREFIX}/include -I${PREFIX}/include/cddlib"
export LDFLAGS="-L${PREFIX}/lib"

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
    --prefix="${PREFIX}"


emmake make -j8
emmake make install MKINSTALLDIRS="mkdir -p"
