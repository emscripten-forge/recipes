#!/usr/bin/env bash

set -eux

export FLAGS="-DNDEBUG -fPIC -fwasm-exceptions"
export CFLAGS="${CFLAGS:-} ${FLAGS} ${EM_FORGE_SIDE_MODULE_CFLAGS}"
export CXXFLAGS="${CXXFLAGS:-} ${FLAGS} ${EM_FORGE_SIDE_MODULE_CFLAGS}"
export LDFLAGS="${LDFLAGS:-} ${EM_FORGE_SIDE_MODULE_LDFLAGS} -fwasm-exceptions"

emscripten_root=$(em-config EMSCRIPTEN_ROOT)
toolchain_path="${emscripten_root}/cmake/Modules/Platform/Emscripten.cmake"

export CMAKE_BUILD_PARALLEL_LEVEL="${CPU_COUNT}"
export CMAKE_ARGS="${CMAKE_ARGS:-} -DCMAKE_TOOLCHAIN_FILE=${toolchain_path}"

# Stripping the installed .so files drops the dylink section needed to load them
$PYTHON -m pip install . --no-deps --no-build-isolation ${PIP_ARGS} -Cinstall.strip=false -vv
