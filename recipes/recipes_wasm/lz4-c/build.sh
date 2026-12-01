#!/bin/bash
set -ex

export CFLAGS="$CFLAGS $EM_FORGE_SIDE_MODULE_CFLAGS"
export LDFLAGS="$LDFLAGS $EM_FORGE_SIDE_MODULE_LDFLAGS"

# Build
# lz4 1.11.0 renamed HAVE_MULTITHREAD to MULTITHREAD in lib/, and the "lib"
# target now depends on the shared library even with BUILD_SHARED=no, so
# build the static library and the CLI explicitly.
emmake make PREFIX=${PREFIX} CFLAGS="${CFLAGS}" LDFLAGS="${LDFLAGS}" HAVE_MULTITHREAD=0 MULTITHREAD=0 BUILD_SHARED=no VERBOSE=1 liblz4.a lz4

# Install
emmake make install PREFIX=${PREFIX} HAVE_MULTITHREAD=0 MULTITHREAD=0 BUILD_SHARED=no

# Install CMake config file
mkdir -p ${PREFIX}/lib/cmake/lz4
sed "s/@VERSION@/${PKG_VERSION}/g" ${RECIPE_DIR}/lz4Config.cmake > ${PREFIX}/lib/cmake/lz4/lz4Config.cmake
