# Build libf3d for wasm.
#
# F3D links against VTK, so the wasm VTK package must provide RenderingGridAxes:
# library/CMakeLists.txt aborts configuration without it on VTK >= 9.4.20250513.
# That module sits in the default-enabled Rendering group, so the stock vtk
# recipe satisfies it; if it ever turns up missing, enable it there rather than
# here.
#
# F3D installs its static libraries and public headers only for shared builds,
# so the C++ artifacts are staged from the build tree below.
set -euo pipefail

vtk_dirs=("${PREFIX}"/lib/cmake/vtk-*)


# CHROMIUM_EXECUTABLE is mandatory: webassembly/testing/CMakeLists.txt runs
# find_program() and aborts when it finds nothing. A cached value skips the
# search, and "unused" is not a CMake false value, so the guard passes.
#
# BUILD_TESTING=OFF keeps vtk_module_scan(ENABLE_TESTS OFF) from pulling the
# TEST_DEPENDS modules (TestingCore, IOPLY, IOHDF) into the vtkext targets, and
# skips F3D's LFS test-data size check.
#
# F3D_MODULE_UI=OFF compiles vtkF3DObjectFactory down to its console output
# window branch and registers no ImGui actor or observer, which keeps the
# module small and avoids the ImGui dependency. F3D_MODULE_CLIP=OFF skips the
# clipboard subproject.
#
# The exception flags match VTK's build so there is one EH model across VTK,
# F3D, and the kernel. -fwasm-exceptions is not optional: f3dPlugin.cmake
# appends plain -fexceptions to every plugin target, and emcc rejects that
# together with -sSUPPORT_LONGJMP=wasm unless the wasm EH model is selected too.
emcmake cmake \
    -S . \
    -B build \
    -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DBUILD_SHARED_LIBS=OFF \
    -DBUILD_TESTING=OFF \
    -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
    -DCHROMIUM_EXECUTABLE=unused \
    -DF3D_MODULE_UI=OFF \
    -DF3D_MODULE_CLIP=OFF \
    -DF3D_PLUGIN_BUILD_HDF=OFF \
    -DCMAKE_PREFIX_PATH="${PREFIX}" \
    -DCMAKE_FIND_ROOT_PATH="${PREFIX}" \
    -DVTK_DIR="${vtk_dirs[0]}" \
    -DCMAKE_C_FLAGS="${CFLAGS:-} -fwasm-exceptions -sSUPPORT_LONGJMP=wasm" \
    -DCMAKE_CXX_FLAGS="${CXXFLAGS:-} -fwasm-exceptions -sSUPPORT_LONGJMP=wasm" \
    "$@"

