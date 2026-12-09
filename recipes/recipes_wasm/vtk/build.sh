#!/bin/bash
set -euo pipefail

shared=OFF
wrapping=OFF
python_flags=
python_args=()
if [[ "${PKG_NAME:-}" == vtk-python ]]; then
    shared=ON
    wrapping=ON
    python_flags=-fwasm-exceptions
    native_prefix="${PWD}/native-tools"
    native_cc="${CC_FOR_BUILD:-${CC:-cc}}"
    native_cxx="${CXX_FOR_BUILD:-${CXX:-c++}}"
    [[ "${native_cc##*/}" != emcc* ]] || native_cc=cc
    [[ "${native_cxx##*/}" != em++* ]] || native_cxx=c++
    env -u AR -u RANLIB -u NM -u STRIP \
        CC="${native_cc}" CXX="${native_cxx}" CFLAGS= CXXFLAGS= LDFLAGS= \
        cmake -S . -B native-build -G Ninja \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX="${native_prefix}" \
        -DBUILD_SHARED_LIBS=OFF \
        -DVTK_BUILD_COMPILE_TOOLS_ONLY=ON \
        -DVTK_ENABLE_WRAPPING=ON \
        -DVTK_ENABLE_REMOTE_MODULES=OFF \
        -DVTK_BUILD_TESTING=OFF
    ninja -C native-build install
    python_args=(
        -DVTK_WRAP_PYTHON=ON
        -DVTK_BUILD_TESTING=OFF
        -DVTK_INSTALL_SDK=OFF
        -DVTK_INSTALL_PYTHON_EXES=OFF
        -DCMAKE_CROSSCOMPILING_EMULATOR=
        -DCMAKE_FIND_ROOT_PATH="${PREFIX};${native_prefix}"
        -DVTKCompileTools_DIR="${native_prefix}/lib/cmake/vtkcompiletools-9.7"
        -DVTK_PYTHON_SITE_PACKAGES_SUFFIX="lib/python${PY_VER}/site-packages"
        -DPython3_EXECUTABLE="${PYTHON}"
        -DPython3_INCLUDE_DIR="${PREFIX}/include/python${PY_VER}"
        -DPython3_LIBRARY="${PREFIX}/lib/libpython${PY_VER}.a"
        -DCMAKE_SHARED_LINKER_FLAGS="${LDFLAGS:-} -sSIDE_MODULE=1 -fwasm-exceptions -sSUPPORT_LONGJMP=wasm"
        -DCMAKE_MODULE_LINKER_FLAGS="${LDFLAGS:-} -sSIDE_MODULE=1 -fwasm-exceptions -sSUPPORT_LONGJMP=wasm"
    )
fi

mkdir build
cd build


# sdl2
if true; then
    $EMSCRIPTEN_FORGE_EMSDK_DIR/upstream/emscripten/embuilder build sdl2 --pic
fi

# Configure step
emcmake cmake  ${CMAKE_ARGS} .. \
    -GNinja \
    -DBUILD_SHARED_LIBS:BOOL="${shared}" \
    -DCMAKE_BUILD_TYPE:STRING=Release \
    -DVTK_ENABLE_LOGGING:BOOL=OFF \
    -DVTK_ENABLE_WRAPPING:BOOL="${wrapping}" \
    -DVTK_ENABLE_WEBGPU:BOOL=OFF \
    -DVTK_WRAP_JAVASCRIPT=OFF \
    -DVTK_ENABLE_REMOTE_MODULES=OFF \
    -DVTK_WEBASSEMBLY_THREADS=OFF \
    -DVTK_WEBASSEMBLY_64_BIT="$([[ "${target_platform}" == emscripten-wasm64 ]] && echo ON || echo OFF)" \
    -DCMAKE_C_FLAGS="${CFLAGS:-} -sSUPPORT_LONGJMP=wasm ${python_flags}" \
    -DCMAKE_CXX_FLAGS="${CXXFLAGS:-} -sSUPPORT_LONGJMP=wasm ${python_flags}" \
    -DVTK_MODULE_ENABLE_VTK_FiltersCore=YES \
    -DVTK_MODULE_ENABLE_VTK_FiltersGeneral=YES \
    -DVTK_MODULE_ENABLE_VTK_FiltersGeometry=YES \
    -DVTK_MODULE_ENABLE_VTK_FiltersSources=YES \
    -DVTK_MODULE_ENABLE_VTK_FiltersModeling=YES \
    -DVTK_MODULE_ENABLE_VTK_RenderingCore=YES \
    -DVTK_MODULE_ENABLE_VTK_RenderingOpenGL2=YES \
    -DVTK_MODULE_ENABLE_VTK_RenderingUI=YES \
    -DVTK_MODULE_ENABLE_VTK_RenderingFreeType=YES \
    -DVTK_MODULE_ENABLE_VTK_RenderingAnnotation=YES \
    -DVTK_MODULE_ENABLE_VTK_InteractionStyle=YES \
    -DVTK_MODULE_ENABLE_VTK_InteractionWidgets=YES \
    -DVTK_MODULE_ENABLE_VTK_IOLegacy=YES \
    -DVTK_MODULE_ENABLE_VTK_IOXML=YES \
    -DVTK_MODULE_ENABLE_VTK_IOGeometry=YES \
    -DVTK_MODULE_ENABLE_VTK_IOImport=YES \
    -DVTK_MODULE_ENABLE_VTK_IOPLY=YES \
    -DVTK_MODULE_ENABLE_VTK_IOCityGML=YES \
    -DVTK_MODULE_ENABLE_VTK_RenderingVolumeOpenGL2=YES \
    -DVTK_MODULE_ENABLE_VTK_RenderingGridAxes=YES \
    -DVTK_GROUP_ENABLE_MPI:STRING=DONT_WANT \
    -DVTK_GROUP_ENABLE_Qt:STRING=DONT_WANT \
    -DVTK_GROUP_ENABLE_StandAlone:STRING=DONT_WANT \
    -DVTK_GROUP_ENABLE_Web:STRING=DONT_WANT \
    -DVTK_MODULE_ENABLE_VTK_hdf5:STRING=NO \
    -DVTK_MODULE_ENABLE_VTK_RenderingContextOpenGL2:STRING=DONT_WANT \
    -DVTK_MODULE_ENABLE_VTK_RenderingLICOpenGL2:STRING=DONT_WANT \
    -DVTK_MODULE_ENABLE_VTK_RenderingCellGrid:STRING=NO \
    -DVTK_MODULE_ENABLE_VTK_sqlite:STRING=NO \
    -DVTK_MODULE_ENABLE_VTK_RenderingWebGPU=NO \
    -DVTK_MODULE_ENABLE_VTK_IOEnSight=NO \
    "${python_args[@]}" \
    -DCMAKE_INSTALL_PREFIX=$PREFIX  

# Build step
ninja install
