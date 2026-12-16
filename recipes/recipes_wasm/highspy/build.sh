#!/usr/bin/env bash

set -eux

export FLAGS="-DNDEBUG -fPIC -fwasm-exceptions"
export CFLAGS="${CFLAGS:-} ${FLAGS}"
export CXXFLAGS="${CXXFLAGS:-} ${FLAGS}"
export LDFLAGS="${LDFLAGS:-} -shared -fwasm-exceptions"

export CMAKE_BUILD_PARALLEL_LEVEL="${CPU_COUNT}"
export CMAKE_ARGS="${CMAKE_ARGS:-} -DCMAKE_STRIP=FALSE -DCMAKE_SHARED_MODULE_PREFIX="

$PYTHON -m pip install . --no-deps --no-build-isolation ${PIP_ARGS} -vv
