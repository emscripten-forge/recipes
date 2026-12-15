#!/usr/bin/env bash

set -eux

export CMAKE_BUILD_PARALLEL_LEVEL="${CPU_COUNT}"
export CMAKE_ARGS="${CMAKE_ARGS:-} -DBUILD_SHARED_LIBS=ON"

${PYTHON} -m pip install . --no-deps --no-build-isolation ${PIP_ARGS} -vv
