#!/bin/bash
set -e

# wasm64: -m64 for every emcc call, also the one that builds the sdl3 port
if [ "$target_platform" == "emscripten-wasm64" ]; then
    export EMCC_CFLAGS="${EMCC_CFLAGS} -m64"
fi

mkdir _build && cd _build
emcmake cmake .. -GNinja ${CMAKE_ARGS} \
    -DCMAKE_INSTALL_PREFIX=$PREFIX -DCMAKE_PREFIX_PATH=$PREFIX -DCMAKE_INSTALL_LIBDIR=lib \
    -DCMAKE_PROJECT_INCLUDE=${RECIPE_DIR}/sdl3_runtime.cmake \
    -DBUILD_SHARED_LIBS=OFF -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
    -DSDLTTF_VENDORED=OFF -DSDLTTF_HARFBUZZ=ON -DSDLTTF_PLUTOSVG=OFF \
    -DSDLTTF_STRICT=ON -DSDLTTF_SAMPLES=OFF \
    -DFREETYPE_LIBRARY=$PREFIX/lib/libfreetype.a \
    -DFREETYPE_INCLUDE_DIRS=$PREFIX/include/freetype2 \
    -Dharfbuzz_LIBRARY=$PREFIX/lib/libharfbuzz.a \
    -Dharfbuzz_INCLUDE_PATH=$PREFIX/include/harfbuzz
ninja install
