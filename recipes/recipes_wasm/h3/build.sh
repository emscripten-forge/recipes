#!/usr/bin/env bash

set -eux

export CFLAGS="${CFLAGS:-} ${EM_FORGE_SIDE_MODULE_CFLAGS:-} ${EM_FORGE_SIDE_MODULE_LDFLAGS:-}"
export CXXFLAGS="${CXXFLAGS:-} ${EM_FORGE_SIDE_MODULE_CFLAGS:-} ${EM_FORGE_SIDE_MODULE_LDFLAGS:-}"
export LDFLAGS="${LDFLAGS:-} ${EM_FORGE_SIDE_MODULE_LDFLAGS:-}"
export CMAKE_BUILD_PARALLEL_LEVEL="${CPU_COUNT}"

${PYTHON} -m pip install . --no-deps --no-build-isolation ${PIP_ARGS} -vv
