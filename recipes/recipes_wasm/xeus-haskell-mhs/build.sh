#!/bin/bash
set -euxo pipefail

cmake ${CMAKE_ARGS} -S . -B build -GNinja \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX="$PREFIX" \
  -DCMAKE_PREFIX_PATH="$PREFIX" \
  -DCMAKE_FIND_ROOT_PATH_MODE_PACKAGE=ON \
  -DCMAKE_CXX_FLAGS="${CXXFLAGS:-} -I$PREFIX/include" \
  -DXEUS_HASKELL_BUILD_GHC=OFF \
  -DXEUS_HASKELL_MICROHS_ROOT="$BUILD_PREFIX/share/microhs"
ninja -C build install
