#!/bin/bash
set -euo pipefail

bash "${RECIPE_DIR}/configure.sh" \
    -DF3D_BINDINGS_PYTHON=ON \
    -DPYBIND11_FINDPYTHON=ON \
    -Dpybind11_DIR="${PREFIX}/share/cmake/pybind11" \
    -DPython_EXECUTABLE="${PYTHON}" \
    -DPython_INCLUDE_DIR="${PREFIX}/include/python${PY_VER}" \
    -DPython_LIBRARY="${PREFIX}/lib/libpython${PY_VER}.a" \
    -DCMAKE_MODULE_LINKER_FLAGS="${LDFLAGS:-} -shared -fwasm-exceptions -sSUPPORT_LONGJMP=wasm"
emmake ninja -C build -j "${CPU_COUNT:-4}" pyf3d
mkdir -p "${PREFIX}/lib/python${PY_VER}/site-packages/f3d"
cp build/f3d/__init__.py build/f3d/pyf3d*.so "${PREFIX}/lib/python${PY_VER}/site-packages/f3d/"
