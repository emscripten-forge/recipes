#!/bin/bash
set -eux

export CMAKE_PREFIX_PATH=$PREFIX
export CMAKE_SYSTEM_PREFIX_PATH=$PREFIX

# the emscripten activation makes `cmake` wrap `emcmake cmake`,
# so build and install go through ninja directly
cmake ${CMAKE_ARGS} -S . -B build_wasm -GNinja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_PREFIX_PATH=$PREFIX \
    -DCMAKE_INSTALL_PREFIX=$PREFIX \
    -DCMAKE_FIND_ROOT_PATH_MODE_PACKAGE=ON

ninja -C build_wasm install
