#!/bin/bash
set -ex

# The GHC Wasm toolchain setup needs a native compiler, not emcc.
export CC_FOR_BUILD="$(command -v gcc)"
emcmake cmake \
  -S "$PWD" \
  -B build \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_PROJECT_INCLUDE="$RECIPE_DIR/xeus-targets.cmake" \
  -DCMAKE_INSTALL_PREFIX="$PREFIX" \
  -DCMAKE_PREFIX_PATH="$PREFIX" \
  -DCMAKE_FIND_ROOT_PATH_MODE_PACKAGE=ON \
  -DCMAKE_C_FLAGS="" \
  -DCMAKE_CXX_FLAGS="" \
  -DCMAKE_EXE_LINKER_FLAGS="" \
  -DCMAKE_SHARED_LINKER_FLAGS="" \
  -DCMAKE_SYSTEM_NAME=Emscripten
cmake --build build --config Release
cmake --install build --config Release
