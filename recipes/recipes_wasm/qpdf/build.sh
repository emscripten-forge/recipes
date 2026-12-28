#!/bin/bash
set -e

export CFLAGS="$CFLAGS -fwasm-exceptions -fPIC"
export CXXFLAGS="$CXXFLAGS -fwasm-exceptions -fPIC"
export LDFLAGS="$LDFLAGS -fwasm-exceptions -fPIC"
export PKG_CONFIG_PATH="${PREFIX}/lib/pkgconfig"

mkdir -p build && cd build

# native crypto: no OpenSSL needed
emcmake cmake ${CMAKE_ARGS} \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=${PREFIX} \
      -DCMAKE_INSTALL_LIBDIR=lib \
      -DBUILD_SHARED_LIBS=OFF \
      -DBUILD_STATIC_LIBS=ON \
      -DUSE_IMPLICIT_CRYPTO=OFF \
      -DREQUIRE_CRYPTO_NATIVE=ON \
      -DBUILD_DOC=OFF \
      ..

# the library only; skip the CLI tools, tests and examples
emmake make -j${CPU_COUNT} libqpdf

cmake -DCMAKE_INSTALL_COMPONENT=dev -P cmake_install.cmake
cmake -DCMAKE_INSTALL_COMPONENT=lib -P cmake_install.cmake
