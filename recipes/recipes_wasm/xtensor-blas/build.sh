#!/bin/bash
set -e

# No ABI patching of the vendored cxxblas/cxxlapack headers is needed (and must
# not be done): upstream xtensor-blas already declares the true Fortran/CBLAS
# ABI (void-returning subroutines). The openblas recipe builds with FC=flang-new,
# which uses that same ABI, so the declarations match the library as shipped.
# Previous versions of this recipe rewrote "void" return types to "INTEGER" /
# "CBLAS_INT" with sed to match an f2c-style openblas build; that made every
# BLAS/LAPACK call fail at wasm link time ("imported function does not match
# the expected type") once openblas moved to the true Fortran ABI.

# Configure step
mkdir -p build
cd build

emcmake cmake \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX=$PREFIX \
    -DCMAKE_FIND_ROOT_PATH=$PREFIX \
    ..

# Build and Install step
emmake make -j8 install
