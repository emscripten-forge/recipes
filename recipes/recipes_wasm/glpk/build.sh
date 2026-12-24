#!/bin/bash

if [[ "${target_platform}" == "emscripten-wasm64" ]]; then
    host="wasm64-unknown-emscripten"
elif [[ "${target_platform}" == "emscripten-wasm32" ]]; then
    host="wasm32-unknown-emscripten"
else
    echo "Unsupported target_platform: ${target_platform}" >&2
    exit 1
fi

CFLAGS="-fPIC" emconfigure ./configure  --prefix=$PREFIX --host="${host}"
emmake make -j ${CPU_COUNT:-3} install


rm -r $PREFIX/bin/glpsol
