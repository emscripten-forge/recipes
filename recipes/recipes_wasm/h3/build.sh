#!/usr/bin/env bash

set -eux

export CMAKE_BUILD_PARALLEL_LEVEL="${CPU_COUNT}"

${PYTHON} -m pip install . --no-deps --no-build-isolation ${PIP_ARGS} -vv
