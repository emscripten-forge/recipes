#!/bin/bash
set -euo pipefail

emcmake cmake -S . -B build \
  -G Ninja \
  ${CMAKE_ARGS} \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX="${PREFIX}" \
  -DCMAKE_INSTALL_LIBDIR=lib \
  -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
  -DBUILD_SHARED_LIBS=OFF \
  -DLLAMA_BUILD_IS_DEV=OFF \
  -DLLAMA_USE_SYSTEM_GGML=ON \
  -DLLAMA_WASM_MEM64=OFF \
  -DLLAMA_BUILD_COMMON=OFF \
  -DLLAMA_BUILD_APP=OFF

emmake ninja -C build -j"${CPU_COUNT}"

emmake ninja -C build install
