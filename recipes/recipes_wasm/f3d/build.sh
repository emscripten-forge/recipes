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

python_args=()
if [[ "${PKG_NAME:-}" == f3d-python ]]; then
    python_args=(
        -DF3D_BINDINGS_PYTHON=ON
        -DPYBIND11_FINDPYTHON=ON
        -Dpybind11_DIR="${PREFIX}/share/cmake/pybind11"
        -DPython_EXECUTABLE="${PYTHON}"
        -DPython_INCLUDE_DIR="${PREFIX}/include/python${PY_VER}"
        -DPython_LIBRARY="${PREFIX}/lib/libpython${PY_VER}.a"
        -DCMAKE_MODULE_LINKER_FLAGS="${LDFLAGS:-} -sSIDE_MODULE=1 -fwasm-exceptions -sSUPPORT_LONGJMP=wasm"
    )
fi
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
    -DVTK_DIR="${vtk_dirs[0]}" \
    -DCMAKE_C_FLAGS="${CFLAGS:-} -fwasm-exceptions -sSUPPORT_LONGJMP=wasm" \
    -DCMAKE_CXX_FLAGS="${CXXFLAGS:-} -fwasm-exceptions -sSUPPORT_LONGJMP=wasm" \
    "${python_args[@]}"

# The f3djs embind module is for browser applications, not these packages.
if [[ "${PKG_NAME:-}" == f3d-python ]]; then
    emmake ninja -C build -j "${CPU_COUNT:-4}" pyf3d
    mkdir -p "${PREFIX}/lib/python${PY_VER}/site-packages/f3d"
    cp build/f3d/__init__.py build/f3d/pyf3d*.so "${PREFIX}/lib/python${PY_VER}/site-packages/f3d/"
    exit 0
fi
emmake ninja -C build -j "${CPU_COUNT:-4}" libf3d

mkdir -p "${PREFIX}/lib" "${PREFIX}/include/f3d"

# CMAKE_ARCHIVE_OUTPUT_DIRECTORY puts every static archive in build/lib.
for archive in build/lib/*.a; do
    cp "${archive}" "${PREFIX}/lib/"
done

# The public headers include only "export.h", "options.h" and each other, so
# copying the whole public/ directory plus the two generated headers is enough
# for "#include <f3d/engine.h>" to resolve.
cp library/public/*.h "${PREFIX}/include/f3d/"
cp build/library/public/export.h build/library/public/options.h "${PREFIX}/include/f3d/"

test -f "${PREFIX}/lib/libf3d.a"
test -f "${PREFIX}/include/f3d/engine.h"
test -f "${PREFIX}/include/f3d/options.h"
