#!/bin/bash

# No stable ABI (abi3) module on Emscripten, as for Pyodide builds
export PYODIDE=1

# Let cmake build MODULE libraries on Emscripten
export CMAKE_ARGS="${CMAKE_ARGS} -DCMAKE_PROJECT_INCLUDE=${RECIPE_DIR}/overwriteProp.cmake"

${PYTHON} -m pip install . -vv
