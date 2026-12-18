#!/bin/bash
set -eux

export USE_SYSTEM_DEPS=ON
export BUILD_THREADS="${CPU_COUNT}"
export PKG_CONFIG_PATH="${PREFIX}/lib/pkgconfig"
export CMAKE_GENERATOR="Unix Makefiles"
export CFLAGS="${CFLAGS:-} -fwasm-exceptions -fPIC"
export CXXFLAGS="${CXXFLAGS:-} -fwasm-exceptions -fPIC"
export LDFLAGS="${LDFLAGS:-} -fwasm-exceptions"
# local_build.py forces Release; CMAKE_ARGS comes later and wins. Keep the dylink
# metadata that pybind11's Release-mode stripping would remove.
export CMAKE_ARGS="${CMAKE_ARGS} -DCMAKE_BUILD_TYPE=RelWithDebInfo"

${PYTHON} -m pip install . ${PIP_ARGS}
