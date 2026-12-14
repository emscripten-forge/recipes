#!/usr/bin/env bash

# Setup toolchain
emscripten_root=$(em-config EMSCRIPTEN_ROOT)
toolchain_path="${emscripten_root}/cmake/Modules/Platform/Emscripten.cmake"

# Setup build arguments
export CMAKE_BUILD_PARALLEL_LEVEL="${CPU_COUNT}"   
export CMAKE_ARGS="${CMAKE_ARGS} -DCMAKE_TOOLCHAIN_FILE=${toolchain_path} -DCMAKE_PROJECT_INCLUDE=${RECIPE_DIR}/overwriteProp.cmake"

# iminuit builds with -Werror, which fails on clang warnings (e.g. -Wsign-compare in fcn.cpp)
sed -i -E 's/-Werror(=[a-z-]+)?//g' CMakeLists.txt

$PYTHON -m pip install . ${PIP_ARGS}
