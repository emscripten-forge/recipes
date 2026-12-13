#!/usr/bin/env bash
set -e

# Setup toolchain
emscripten_root=$(em-config EMSCRIPTEN_ROOT)
toolchain_path="${emscripten_root}/cmake/Modules/Platform/Emscripten.cmake"

# CMakeLists.txt unconditionally adds -pthread on UNIX, which makes the module
# require shared memory and fails to load in the non-threaded wasm runtime.
sed -i 's/ -pthread -Wextra/ -Wextra/' CMakeLists.txt

# Shared libraries must be built as side modules
export CFLAGS="$CFLAGS $EM_FORGE_SIDE_MODULE_CFLAGS"
export CXXFLAGS="$CXXFLAGS $EM_FORGE_SIDE_MODULE_CFLAGS"
export LDFLAGS="$LDFLAGS $EM_FORGE_SIDE_MODULE_LDFLAGS"

# Setup build arguments
export CMAKE_GENERATOR="Unix Makefiles"
# Quoted so the flags stay a single CMake argument after CMAKE_ARGS is split
export CMAKE_ARGS="${CMAKE_ARGS} -DEMSCRIPTEN=1 -DUSE_OPENMP=OFF -DCMAKE_TOOLCHAIN_FILE=${toolchain_path} -DCMAKE_SHARED_LINKER_FLAGS='${EM_FORGE_SIDE_MODULE_LDFLAGS}'"

# Stripping the installed .so files drops the dylink section needed to load them
$PYTHON -m pip install . ${PIP_ARGS} -Cinstall.strip=false -vv
