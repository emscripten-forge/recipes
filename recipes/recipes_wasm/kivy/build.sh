#!/bin/bash
set -e

# wasm64: -m64 for every emcc call, also the one that builds the sdl3 port
EMBUILDER_ARCH=""
if [ "$target_platform" == "emscripten-wasm64" ]; then
    export EMCC_CFLAGS="${EMCC_CFLAGS} -m64"
    EMBUILDER_ARCH="--wasm64"
    # wasm-ld's string merging breaks a string of an extension on wasm64
    # (the property "h" of kivy.core.text.text_layout.LayoutLine gets the
    # name ""): -O0 for the linker turns the merging off
    export LDFLAGS="${LDFLAGS} -Wl,-O0"
fi

# SDL3 is part of the pyjs runtime (emscripten's sdl3 port): only its headers
# are needed here, the extensions import its functions from the runtime
embuilder --pic ${EMBUILDER_ARCH} build sdl3
SDL3_INCLUDE=$(em-config CACHE)/sysroot/include/SDL3

export KIVY_CROSS_PLATFORM=emscripten
export USE_SDL3=1
export USE_PANGOFT2=0
export USE_GSTREAMER=0
export USE_THORVG=0
export USE_WAYLAND=0
# setup.py imports kivy
export KIVY_NO_CONFIG=1
export KIVY_NO_FILELOG=1
export KIVY_NO_ARGS=1
export KIVY_SDL3_PATH="${SDL3_INCLUDE}:${PREFIX}/include/SDL3_image:${PREFIX}/include/SDL3_ttf:${PREFIX}/include/SDL3_mixer"
# static: only the extensions that use a library get (the used part of) it
export LDFLAGS="${LDFLAGS} -L${PREFIX}/lib -lSDL3_image -lSDL3_mixer -lSDL3_ttf -lharfbuzz -lfreetype -lpng -lz"

${PYTHON} -m pip install . --prefix="$PREFIX" --no-deps --no-build-isolation -vv
