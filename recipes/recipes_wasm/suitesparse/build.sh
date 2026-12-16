#!/usr/bin/env bash
set -euxo pipefail

export LDFLAGS="${LDFLAGS:-} -s INITIAL_HEAP=512mb -s ALLOW_MEMORY_GROWTH=1 -s MAXIMUM_MEMORY=4GB"

emcmake cmake . \
    -DCMAKE_INSTALL_PREFIX="${PREFIX}" \
    -DCMAKE_PREFIX_PATH="${PREFIX}" \
    -DCMAKE_C_FLAGS="${CFLAGS:-}" \
    -DCMAKE_CXX_FLAGS="${CXXFLAGS:-}" \
    -DCMAKE_EXE_LINKER_FLAGS="${LDFLAGS:-}" \
    -DCMAKE_SHARED_LINKER_FLAGS="${LDFLAGS:-}" \
    -DBUILD_SHARED_LIBS=OFF \
    -DBUILD_STATIC_LIBS=ON \
    -DSUITESPARSE_USE_FORTRAN=OFF \
    -DSUITESPARSE_USE_CUDA=OFF \
    -DSUITESPARSE_USE_OPENMP=OFF \
    -DSUITESPARSE_USE_PYTHON=OFF \
    -DSUITESPARSE_DEMOS=OFF \
    -DBUILD_TESTING=OFF \
    -DBLAS_FOUND=TRUE \
    -DLAPACK_FOUND=TRUE \
    -DBLAS_LIBRARIES="${PREFIX}/lib/libblas.a" \
    -DLAPACK_LIBRARIES="${PREFIX}/lib/liblapack.a" \
    -DBLA_VENDOR=Generic \
    -DSUITESPARSE_ENABLE_PROJECTS="suitesparse_config;mongoose;amd;btf;camd;ccolamd;colamd;cholmod;cxsparse;ldl;klu;umfpack;paru;rbio;spqr;spex"

emmake make -j"${CPU_COUNT:-8}"
emmake make install

# `install(TARGETS ...)` only installs the .js wrapper that Emscripten produces
# for an executable, so copy the matching .wasm next to it. Without this
# bin/suitesparse_mongoose cannot run.
find . -name 'suitesparse_mongoose.wasm' -exec cp {} "${PREFIX}/bin/" \;
