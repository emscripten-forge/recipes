#!/bin/bash
set -e

# The Emscripten CMake toolchain derives CMAKE_SIZEOF_VOID_P from
# CMAKE_C_FLAGS, which stays empty for a CXX-only project. On emscripten-wasm64
# that makes the config version files report a pointer-size mismatch (the
# sparrow dependency is recorded as 64-bit), so pass the flags set by the
# platform activation explicitly.
export CXXFLAGS="${CXXFLAGS} -fPIC"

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

# node loads the shared libraries from next to the test binary
for lib in libsparrow-ipc.so libsparrow.so; do
  if [ -f "${PREFIX}/lib/${lib}" ]; then
    cp "${PREFIX}/lib/${lib}" .
  fi
done

echo "Running simple test..."
node test_simple.js

