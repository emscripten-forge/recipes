#!/bin/bash
set -ex

emcmake cmake \
  -S "$PWD" \
  -B build \
  ${CMAKE_ARGS} \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_CXX_FLAGS="${CXXFLAGS} -I${PREFIX}/include"
emmake make -C build install
