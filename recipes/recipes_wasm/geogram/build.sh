#!/bin/bash
set -e

# nanobind and the cross target python; the compiler activation in
# CMAKE_ARGS makes the extension a proper shared library (side module)
NANOBIND_CMAKE_DIR=$(python -m nanobind --cmake_dir)
CMAKE_ARGS="${CMAKE_ARGS} -Dnanobind_DIR=${NANOBIND_CMAKE_DIR}"
CMAKE_ARGS="${CMAKE_ARGS} -DPython_EXECUTABLE=${PYTHON}"
CMAKE_ARGS="${CMAKE_ARGS} -DPython_INCLUDE_DIR=${PREFIX}/include/python${PY_VER}"
CMAKE_ARGS="${CMAKE_ARGS} -DPython_LIBRARY=${PREFIX}/lib/libpython${PY_VER}.a"
# link the libgeogram package instead of the vendored geogram
CMAKE_ARGS="${CMAKE_ARGS} -DGEOGRAM_LIBRARY=${PREFIX}/lib/libgeogram.so"
CMAKE_ARGS="${CMAKE_ARGS} -DGEOGRAM_INCLUDE_DIR=${PREFIX}/include/geogram1"
export CMAKE_ARGS

# install.strip=false: stripping removes the dylink.0 section, and the
# extension would no longer load as a side module
${PYTHON} -m pip install . --prefix="$PREFIX" --no-deps --no-build-isolation -Cinstall.strip=false -vv
