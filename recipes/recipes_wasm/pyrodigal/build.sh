#!/usr/bin/env bash

set -eux

export FLAGS="-DNDEBUG -fPIC -fwasm-exceptions"
export CFLAGS="${CFLAGS:-} ${FLAGS} ${EM_FORGE_SIDE_MODULE_CFLAGS}"
export CXXFLAGS="${CXXFLAGS:-} ${FLAGS} ${EM_FORGE_SIDE_MODULE_CFLAGS}"
export LDFLAGS="${LDFLAGS:-} ${EM_FORGE_SIDE_MODULE_LDFLAGS} -fwasm-exceptions"

emscripten_root=$(em-config EMSCRIPTEN_ROOT)
toolchain_path="${emscripten_root}/cmake/Modules/Platform/Emscripten.cmake"

export CMAKE_BUILD_PARALLEL_LEVEL="${CPU_COUNT}"
# Quoted so the flags stay a single CMake argument after CMAKE_ARGS is split.
# The extension modules are CMake MODULE targets, so they use the module linker flags.
export CMAKE_ARGS="${CMAKE_ARGS:-} -DCMAKE_TOOLCHAIN_FILE=${toolchain_path} -DCMAKE_MODULE_LINKER_FLAGS='${EM_FORGE_SIDE_MODULE_LDFLAGS}'"

# Stripping the installed .so files drops the dylink section needed to load them
$PYTHON -m pip install . --no-deps --no-build-isolation ${PIP_ARGS} -Cinstall.strip=false -vv
