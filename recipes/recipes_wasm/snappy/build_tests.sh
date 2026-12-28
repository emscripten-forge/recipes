#!/bin/bash
set -e

# The Emscripten CMake toolchain derives CMAKE_SIZEOF_VOID_P from
# CMAKE_C_FLAGS: without -m64 here, SnappyConfigVersion.cmake rejects the
# 64-bit package on emscripten-wasm64.
emcmake cmake -S tests -B build_tests \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_C_FLAGS="${CFLAGS:-}" \
  -DCMAKE_CXX_FLAGS="${CXXFLAGS:-}" \
  -DCMAKE_PREFIX_PATH=$PREFIX \
  -DCMAKE_FIND_ROOT_PATH=$PREFIX

emmake make -C build_tests

node build_tests/test_snappy.js
