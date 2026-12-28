#!/bin/bash
set -e

export CFLAGS="$CFLAGS -fwasm-exceptions -fPIC"
export CXXFLAGS="$CXXFLAGS -fwasm-exceptions -fPIC"
export LDFLAGS="$LDFLAGS -fwasm-exceptions -fPIC"

mkdir -p build && cd build

# JIT (asmjit) is not available on wasm: blend2d auto-selects the reference pipeline
emcmake cmake ${CMAKE_ARGS} \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=${PREFIX} \
      -DCMAKE_INSTALL_LIBDIR=lib \
      -DBLEND2D_STATIC=ON \
      -DBLEND2D_TEST=OFF \
      -DBLEND2D_NO_JIT=ON \
      ..

emmake make -j${CPU_COUNT}
emmake make install
