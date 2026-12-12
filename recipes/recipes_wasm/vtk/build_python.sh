#!/bin/bash
set -euo pipefail

native_prefix="${PWD}/native-tools"
env -u AR -u RANLIB -u NM -u STRIP \
    CC="${BUILD_PREFIX}/bin/clang" CXX="${BUILD_PREFIX}/bin/clang++" CFLAGS= CXXFLAGS= LDFLAGS= \
    cmake -S . -B native-build -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="${native_prefix}" \
    -DBUILD_SHARED_LIBS=OFF \
    -DVTK_BUILD_COMPILE_TOOLS_ONLY=ON \
    -DVTK_ENABLE_WRAPPING=ON \
    -DVTK_ENABLE_REMOTE_MODULES=OFF \
    -DVTK_BUILD_TESTING=OFF
ninja -C native-build install

bash "${RECIPE_DIR}/build_common.sh" \
    -DBUILD_SHARED_LIBS:BOOL=ON \
    -DVTK_ENABLE_WRAPPING:BOOL=ON \
    -DVTK_WRAP_PYTHON=ON \
    -DVTK_BUILD_TESTING=OFF \
    -DVTK_INSTALL_SDK=OFF \
    -DVTK_INSTALL_PYTHON_EXES=OFF \
    -DCMAKE_CROSSCOMPILING_EMULATOR= \
    -DCMAKE_FIND_ROOT_PATH="${PREFIX};${native_prefix}" \
    -DVTKCompileTools_DIR="${native_prefix}/lib/cmake/vtkcompiletools-${PKG_VERSION%.*}" \
    -DVTK_PYTHON_SITE_PACKAGES_SUFFIX="lib/python${PY_VER}/site-packages" \
    -DPython3_EXECUTABLE="${PYTHON}" \
    -DPython3_INCLUDE_DIR="${PREFIX}/include/python${PY_VER}" \
    -DPython3_LIBRARY="${PREFIX}/lib/libpython${PY_VER}.a" \
    -DCMAKE_C_FLAGS="${CFLAGS:-} -sSUPPORT_LONGJMP=wasm -fwasm-exceptions" \
    -DCMAKE_CXX_FLAGS="${CXXFLAGS:-} -sSUPPORT_LONGJMP=wasm -fwasm-exceptions" \
    -DCMAKE_SHARED_LINKER_FLAGS="${LDFLAGS:-} -shared -fwasm-exceptions -sSUPPORT_LONGJMP=wasm" \
    -DCMAKE_MODULE_LINKER_FLAGS="${LDFLAGS:-} -shared -fwasm-exceptions -sSUPPORT_LONGJMP=wasm"
