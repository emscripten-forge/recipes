#!/bin/bash
set -e

export CXXFLAGS="${CXXFLAGS} -fPIC"

# The Emscripten CMake toolchain derives CMAKE_SIZEOF_VOID_P from
# CMAKE_C_FLAGS, which stays empty for a CXX-only project. On emscripten-wasm64
# that makes sparrowConfigVersion.cmake record the package as 32-bit, and any
# consumer that enables C (e.g. sparrow-compute) rejects it. Pass the flags
# set by the platform activation explicitly.

# Build and run simple test using CMake
echo "Building simple test with CMake..."

mkdir -p build
cd build

emcmake cmake ../tests/. \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_C_FLAGS="${CFLAGS}" \
  -DCMAKE_CXX_FLAGS="${CXXFLAGS}" \
  -DCMAKE_FIND_ROOT_PATH=$PREFIX \
  -DCMAKE_PREFIX_PATH=$PREFIX

emmake make

# node loads the shared libsparrow.so from next to the test binary
if [ -f "${PREFIX}/lib/libsparrow.so" ]; then
  cp "${PREFIX}/lib/libsparrow.so" .
fi

echo "Running simple test..."
node test_simple.js

