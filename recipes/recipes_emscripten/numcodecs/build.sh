#!/bin/bash
set -euxo pipefail

# numcodecs >= 0.17 builds with meson-python; no SIMD on wasm.
cp "$RECIPE_DIR/emscripten.meson.cross" "$SRC_DIR/emscripten.meson.cross"
sed -i "s|@(PYTHON)|${PYTHON}|g" "$SRC_DIR/emscripten.meson.cross"

# meson finds numpy through pkg-config
export PKG_CONFIG_PATH="$PREFIX/lib/python${PY_VER}/site-packages/numpy/_core/lib/pkgconfig:${PKG_CONFIG_PATH:-}"

${PYTHON} -m pip install . -vvv --no-deps --no-build-isolation \
    -Csetup-args="--cross-file=$SRC_DIR/emscripten.meson.cross" \
    -Csetup-args="-Dsse2=disabled" \
    -Csetup-args="-Davx2=disabled"
