#!/usr/bin/env bash
set -euxo pipefail

export CMAKE_GENERATOR="Unix Makefiles"
# Must match the flags libtorch was built with (exception handling, SIMD, longjmp).
wasm_flags="-fPIC -fwasm-exceptions -msimd128 -mno-tail-call -sSUPPORT_LONGJMP=wasm"
export CFLAGS="${CFLAGS:-} ${wasm_flags}"
export CXXFLAGS="${CXXFLAGS:-} ${wasm_flags}"
export LDFLAGS="${LDFLAGS:-} -O2 ${wasm_flags} -Wl,-rpath,\$ORIGIN -Wl,-rpath,/lib"

# --- extension libraries (_C_stable.so, image_stable.so) ---
cp "${RECIPE_DIR}/CMakeLists.txt" CMakeLists.txt
mkdir -p build && cd build
emcmake cmake ${CMAKE_ARGS:-} \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_PREFIX_PATH="${PREFIX}" \
    -DCMAKE_FIND_ROOT_PATH="${PREFIX}" \
    ..
emmake make -j"${CPU_COUNT}"
cd ..
cp build/out/_C_stable.so build/out/image_stable.so torchvision/

# --- version.py (written by setup.py upstream) ---
base_version="$(head -n1 version.txt | tr -d '[:space:]')"
export BUILD_VERSION="${base_version}"
cat > torchvision/version.py <<PYEOF
__version__ = '${BUILD_VERSION}'
git_version = '${GIT_REV:-4260301135e34180d865426765487113f84e7707}'
from torchvision.extension import _check_cuda_version
if _check_cuda_version() > 0:
    cuda = _check_cuda_version()
PYEOF

# --- Python package ---
cp "${RECIPE_DIR}/setup_wasm.py" setup.py
rm -rf torchvision/csrc
"${PYTHON}" -m pip install . ${PIP_ARGS}
