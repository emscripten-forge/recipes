#!/bin/bash
set -e

# wasm64: -m64 for every emcc call, also the one that builds the sdl3 port
if [ "$target_platform" == "emscripten-wasm64" ]; then
    export EMCC_CFLAGS="${EMCC_CFLAGS} -m64"
fi

mkdir _build && cd _build
# png / jpg with the bundled stb_image: no other library needed
emcmake cmake .. -GNinja ${CMAKE_ARGS} \
    -DCMAKE_INSTALL_PREFIX=$PREFIX -DCMAKE_PREFIX_PATH=$PREFIX -DCMAKE_INSTALL_LIBDIR=lib \
    -DCMAKE_PROJECT_INCLUDE=${RECIPE_DIR}/sdl3_runtime.cmake \
    -DBUILD_SHARED_LIBS=OFF -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
    -DSDLIMAGE_BACKEND_STB=ON -DSDLIMAGE_VENDORED=OFF -DSDLIMAGE_DEPS_SHARED=OFF \
    -DSDLIMAGE_AVIF=OFF -DSDLIMAGE_JXL=OFF -DSDLIMAGE_TIF=OFF -DSDLIMAGE_WEBP=OFF \
    -DSDLIMAGE_SAMPLES=OFF -DSDLIMAGE_TESTS=OFF
ninja install
