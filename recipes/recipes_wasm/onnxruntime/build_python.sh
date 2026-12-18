#!/bin/bash
set -euo pipefail

PY_VER="${PY_VER:?PY_VER not set by cross-python activation}"

export CFLAGS="${CFLAGS:-} ${EMCC_CFLAGS:-} -Wno-pass-failed"
export CXXFLAGS="${CXXFLAGS:-} ${EMCC_CFLAGS:-} -Wno-pass-failed"

# Separate from build.sh: python needs RTTI + exceptions (ORT enables both
# automatically with onnxruntime_ENABLE_PYTHON) and a SIDE_MODULE link.
emcmake cmake --compile-no-warning-as-error -S cmake -B build \
    -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="${PREFIX}" \
    -Donnxruntime_BUILD_WEBASSEMBLY=ON \
    -Donnxruntime_BUILD_WEBASSEMBLY_STATIC_LIB=ON \
    -Donnxruntime_ENABLE_WEBASSEMBLY_SIMD=ON \
    -Donnxruntime_ENABLE_WEBASSEMBLY_THREADS=OFF \
    -Donnxruntime_USE_WEBGPU=ON \
    -Donnxruntime_USE_WEBNN=OFF \
    -Donnxruntime_DISABLE_WASM_EXCEPTION_CATCHING=ON \
    -Donnxruntime_BUILD_UNIT_TESTS=OFF \
    -Donnxruntime_BUILD_BENCHMARKS=OFF \
    -Donnxruntime_USE_FULL_PROTOBUF=OFF \
    -Donnxruntime_WGSL_TEMPLATE=static \
    -Donnxruntime_ENABLE_PYTHON=ON \
    -DPython_EXECUTABLE="${PYTHON}" \
    -DPython_INCLUDE_DIR="${PREFIX}/include/python${PY_VER}" \
    -DPython_NumPy_INCLUDE_DIR="${PREFIX}/lib/python${PY_VER}/site-packages/numpy/_core/include" \
    -DCMAKE_PROJECT_INCLUDE="${RECIPE_DIR}/overwriteProp.cmake" \
    -DCMAKE_SHARED_LINKER_FLAGS="${EM_FORGE_SIDE_MODULE_LDFLAGS} -fwasm-exceptions -sSUPPORT_LONGJMP=wasm" \
    -DFETCHCONTENT_QUIET=OFF

# only the pybind module: skips the libonnxruntime_webassembly.a bundle
emmake ninja -C build -j"${CPU_COUNT}" onnxruntime_pybind11_state

SP="${PREFIX}/lib/python${PY_VER}/site-packages"
ORT_PY="${SRC_DIR}/onnxruntime/python"

mkdir -p "${SP}/onnxruntime/capi" "${SP}/onnxruntime/backend"

cp "${SRC_DIR}/onnxruntime/"*.py "${SP}/onnxruntime/"
cp "${SRC_DIR}/onnxruntime/py.typed" "${SP}/onnxruntime/"
cp "${SRC_DIR}/LICENSE" "${SP}/onnxruntime/"
cp "${SRC_DIR}/ThirdPartyNotices.txt" "${SP}/onnxruntime/"
cp "${SRC_DIR}/docs/Privacy.md" "${SP}/onnxruntime/"
cp "${ORT_PY}/"*.py "${SP}/onnxruntime/capi/"
cp "${ORT_PY}/backend/"*.py "${SP}/onnxruntime/backend/"

sed -e 's/@ONNXRUNTIME_IMPORT_PYTORCH_TO_RESOLVE_DLLS@//' \
    -e 's/@ONNXRUNTIME_SETDLOPENFLAGS_GLOBAL@//' \
    -e 's/@ONNXRUNTIME_SETDLOPENFLAGS_LOCAL@//' \
    "${ORT_PY}/_pybind_state.py.in" > "${SP}/onnxruntime/capi/_pybind_state.py"

MODULE_SO="build/onnxruntime/capi/onnxruntime_pybind11_state.so"
if [ ! -f "${MODULE_SO}" ]; then
    MODULE_SO="$(find build -name 'onnxruntime_pybind11_state.so' -print -quit)"
fi
if [ -z "${MODULE_SO}" ] || [ ! -f "${MODULE_SO}" ]; then
    echo "ERROR: onnxruntime_pybind11_state.so not found in build tree" >&2
    exit 1
fi

EXT_SUFFIX="$("${PYTHON}" -c 'import sysconfig; print(sysconfig.get_config_var("EXT_SUFFIX") or ".so")')"
cp "${MODULE_SO}" "${SP}/onnxruntime/capi/onnxruntime_pybind11_state${EXT_SUFFIX}"

# build_and_package_info.py is written by ORT's setup.py, not by CMake.
# Use the version from the source tree: with a staging output rattler-build does
# not export PKG_VERSION, and VERSION_NUMBER is authoritative for the release.
ORT_VERSION="$(tr -d '[:space:]' < "${SRC_DIR}/VERSION_NUMBER")"
cat > "${SP}/onnxruntime/capi/build_and_package_info.py" <<EOF
package_name = 'onnxruntime'
__version__ = '${ORT_VERSION}'
EOF

rm -rf "${SP}/onnxruntime/__pycache__" "${SP}/onnxruntime/capi/__pycache__"
