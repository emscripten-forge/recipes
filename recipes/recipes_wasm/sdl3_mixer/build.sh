#!/bin/bash
set -e

# wasm64: -m64 for every emcc call, also the one that builds the sdl3 port
if [ "$target_platform" == "emscripten-wasm64" ]; then
    export EMCC_CFLAGS="${EMCC_CFLAGS} -m64"
fi

mkdir _build && cd _build
# only the bundled decoders (wav, aiff, voc, au, dr_mp3, dr_flac, stb_vorbis):
# no other library needed
emcmake cmake .. -GNinja ${CMAKE_ARGS} \
    -DCMAKE_INSTALL_PREFIX=$PREFIX -DCMAKE_PREFIX_PATH=$PREFIX -DCMAKE_INSTALL_LIBDIR=lib \
    -DCMAKE_PROJECT_INCLUDE=${RECIPE_DIR}/sdl3_runtime.cmake \
    -DBUILD_SHARED_LIBS=OFF -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
    -DSDLMIXER_VENDORED=OFF -DSDLMIXER_DEPS_SHARED=OFF \
    -DSDLMIXER_FLAC_LIBFLAC=OFF -DSDLMIXER_FLAC_DRFLAC=ON \
    -DSDLMIXER_MP3_MPG123=OFF -DSDLMIXER_MP3_DRMP3=ON \
    -DSDLMIXER_VORBIS_VORBISFILE=OFF -DSDLMIXER_VORBIS_STB=ON \
    -DSDLMIXER_GME=OFF -DSDLMIXER_MOD=OFF -DSDLMIXER_MIDI=OFF \
    -DSDLMIXER_OPUS=OFF -DSDLMIXER_WAVPACK=OFF \
    -DSDLMIXER_TESTS=OFF -DSDLMIXER_EXAMPLES=OFF
ninja install
