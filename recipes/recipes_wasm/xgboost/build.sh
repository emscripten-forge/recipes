#!/usr/bin/env bash

set -eux

# Flags follow the Pyodide recipe: no pthreads, no stack traces, no fopen64, plus wasm exceptions.
export FLAGS="-DNDEBUG -fPIC -fwasm-exceptions -DDMLC_USE_FOPEN64=0 -DDMLC_ENABLE_STD_THREAD=0 -DDMLC_LOG_STACK_TRACE=0"
export CFLAGS="${CFLAGS:-} ${FLAGS}"
export CXXFLAGS="${CXXFLAGS:-} ${FLAGS}"
export LDFLAGS="${LDFLAGS:-} -shared -fwasm-exceptions"

# The patched packager reads the compiler-provided CMake arguments and these
# additional settings for the libxgboost build.
export XGBOOST_EXTRA_CMAKE_ARGS="${CMAKE_ARGS:-} -DCMAKE_BUILD_TYPE=Release -DCMAKE_STRIP=FALSE"

$PYTHON -m pip install . --no-deps --no-build-isolation -Cuse_openmp=false ${PIP_ARGS} -vv
