#!/bin/bash
set -e

# skia-pathops vendors the Skia subset it needs; there is no shared libskia
# package to link against, so build it here with Skia's own gn/ninja setup
# for the wasm toolchain.
# wasm64: every emcc invocation (Skia's gn build included) has to target
# memory64; emcc reads EMCC_CFLAGS itself, so the gn-generated commands pick
# it up too.
if [ "$target_platform" == "emscripten-wasm64" ]; then
    export EMCC_CFLAGS="${EMCC_CFLAGS} -m64"
fi

SKIA_DIR="${SRC_DIR}/src/cpp/skia-builder/skia"
SKIA_OUT="${SKIA_DIR}/out/wasm"

GN_ARGS='target_os="wasm" target_cpu="wasm"'
GN_ARGS="${GN_ARGS} is_official_build=true is_debug=false"
GN_ARGS="${GN_ARGS} skia_emsdk_dir=\"${EMSCRIPTEN_FORGE_EMSDK_DIR}\""
# Nothing but paths/geometry is needed: no GPU, pdf, fonts, codecs or
# third party libraries (their sources are not in the sdist anyway).
GN_ARGS="${GN_ARGS} skia_enable_pdf=false skia_enable_ganesh=false"
GN_ARGS="${GN_ARGS} skia_enable_skottie=false skia_enable_skshaper=false"
GN_ARGS="${GN_ARGS} skia_enable_fontmgr_empty=true"
GN_ARGS="${GN_ARGS} skia_use_dng_sdk=false skia_use_expat=false"
GN_ARGS="${GN_ARGS} skia_use_freetype=false skia_use_fontconfig=false"
GN_ARGS="${GN_ARGS} skia_use_fonthost_mac=false skia_use_gl=false"
GN_ARGS="${GN_ARGS} skia_use_harfbuzz=false skia_use_icu=false"
GN_ARGS="${GN_ARGS} skia_use_libjpeg_turbo_encode=false"
GN_ARGS="${GN_ARGS} skia_use_libjpeg_turbo_decode=false"
GN_ARGS="${GN_ARGS} skia_use_libpng_encode=false skia_use_libpng_decode=false"
GN_ARGS="${GN_ARGS} skia_use_libwebp_encode=false skia_use_libwebp_decode=false"
# with the encoders off, these are what provide SkPngEncoder/SkJpegEncoder/
# SkWebpEncoder for the code that still references them
GN_ARGS="${GN_ARGS} skia_use_no_jpeg_encode=true skia_use_no_png_encode=true"
GN_ARGS="${GN_ARGS} skia_use_no_webp_encode=true"
GN_ARGS="${GN_ARGS} skia_use_piex=false skia_use_xps=false"
GN_ARGS="${GN_ARGS} skia_use_zlib=false skia_use_wuffs=false skia_use_lua=false"
GN_ARGS="${GN_ARGS} skia_enable_spirv_validation=false"

gn gen "${SKIA_OUT}" --root="${SKIA_DIR}" --args="${GN_ARGS}"
ninja -C "${SKIA_OUT}" skia

# setup.py: link against the libskia.a we just built, no gn/venv of its own.
export BUILD_SKIA_FROM_SOURCE=0
export SKIA_LIBRARY_DIR="${SKIA_OUT}"
# the stable ABI is for prebuilt wheels; keep the plain 3.14 extension module
export USE_PY_LIMITED_API=0
export SETUPTOOLS_SCM_PRETEND_VERSION="${PKG_VERSION}"

"${PYTHON}" -m pip install . --prefix="$PREFIX" --no-deps --no-build-isolation -vv
