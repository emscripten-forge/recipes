#!/bin/bash
set -euo pipefail

emcmake cmake -S tests -B build_tests \
    -GNinja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_PREFIX_PATH="${PREFIX}" \
    -DCMAKE_FIND_ROOT_PATH="${PREFIX}" \
    -DVTK_DIR="${PREFIX}/lib/cmake/vtk-$1" \
    -DCMAKE_C_FLAGS="${CFLAGS:-} -sSUPPORT_LONGJMP=wasm -fwasm-exceptions" \
    -DCMAKE_CXX_FLAGS="${CXXFLAGS:-} -sSUPPORT_LONGJMP=wasm -fwasm-exceptions" \
    -DCMAKE_EXE_LINKER_FLAGS="${LDFLAGS:-} -sSUPPORT_LONGJMP=wasm -fwasm-exceptions"

emmake ninja -C build_tests
node build_tests/smoke.js
