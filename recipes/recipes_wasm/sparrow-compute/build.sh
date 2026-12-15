#!/bin/bash
set -e

export CXXFLAGS="${CXXFLAGS} -fPIC"

# sparrow's version file rejects a different pointer size (32bit vs wasm64);
# we only consume its headers, so disable that check.
sed -i 's/^if(CMAKE_SIZEOF_VOID_P AND NOT.*/if(FALSE)/' $PREFIX/share/cmake/sparrow/sparrowConfigVersion.cmake

mkdir -p build
cd build

emcmake cmake ${CMAKE_ARGS} .. \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_FIND_ROOT_PATH=$PREFIX \
  -DCMAKE_INSTALL_PREFIX=$PREFIX \
  -DFETCH_DEPENDENCIES_WITH_CMAKE=OFF \
  -DBUILD_TESTS=OFF \
  -DBUILD_BENCHMARKS=OFF

emmake make -j${CPU_COUNT}
emmake make install
