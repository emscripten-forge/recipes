#!/bin/bash
set -e

# nanobind and the cross target python, as in pyb2d3
NANOBIND_CMAKE_DIR=$(python -m nanobind --cmake_dir)
CMAKE_ARGS="${CMAKE_ARGS} -Dnanobind_DIR=${NANOBIND_CMAKE_DIR}"
# build the extension as an emscripten side module
CMAKE_ARGS="${CMAKE_ARGS} -DCMAKE_PROJECT_INCLUDE=${RECIPE_DIR}/overwriteProp.cmake"
CMAKE_ARGS="${CMAKE_ARGS} -DPython_EXECUTABLE=${PYTHON}"
CMAKE_ARGS="${CMAKE_ARGS} -DPython_INCLUDE_DIR=${PREFIX}/include/python${PY_VER}"
CMAKE_ARGS="${CMAKE_ARGS} -DPython_LIBRARY=${PREFIX}/lib/libpython${PY_VER}.a"
# link the libgeogram package instead of the vendored geogram
CMAKE_ARGS="${CMAKE_ARGS} -DGEOGRAM_LIBRARY=${PREFIX}/lib/libgeogram.so"
CMAKE_ARGS="${CMAKE_ARGS} -DGEOGRAM_INCLUDE_DIR=${PREFIX}/include/geogram1"
export CMAKE_ARGS

${PYTHON} -m pip install . --prefix="$PREFIX" --no-deps --no-build-isolation -vv
