#!/bin/bash
set -e

# wasm64: -m64 for every emcc call, also the ones that build the ports;
# embuilder has a flag of its own
EMBUILDER_ARCH=""
if [ "$target_platform" == "emscripten-wasm64" ]; then
    export EMCC_CFLAGS="${EMCC_CFLAGS} -m64"
    EMBUILDER_ARCH="--wasm64"
fi

# SDL2 and SDL2_image / _mixer / _ttf from emscripten's ports, as position
# independent code and with wasm longjmp: the same set (and formats) as
# pygame-ce's own Pyodide build (pyproject.toml [tool.cibuildwheel.pyodide])
# and Pyodide's recipe.
touch dummy.c
PORT_FLAGS="-sSUPPORT_LONGJMP=wasm -sSIDE_MODULE=1 -fPIC"
emcc dummy.c -o dummy.so ${PORT_FLAGS} "--use-port=sdl2_image:formats=bmp,gif,jpg,lbm,pcx,png,pnm,qoi,svg,tga,xcf,xpm,xv"
emcc dummy.c -o dummy.so ${PORT_FLAGS} -sUSE_FREETYPE=1
embuilder --pic ${EMBUILDER_ARCH} build sdl2 libhtml5 sdl2_ttf 'sdl2_mixer:formats=ogg,mp3,mod,mid'

# wasm64: wasm-opt fails on a memory64 side module with SDL2's EM_ASM data
# ("Segment data not found between symbols __start_em_lib_deps ..."). Without
# -O2 in EMCC_CFLAGS the link does not run it; the sources are still compiled
# optimized (meson's release build type)
if [ "$target_platform" == "emscripten-wasm64" ]; then
    export EMCC_CFLAGS="${EMCC_CFLAGS/-O2/}"
fi

${PYTHON} -m pip install . -vv --no-deps --no-build-isolation \
    -Csetup-args="--cross-file=${MESON_CROSS_PYTHON_FILE}" \
    -Csetup-args="-Demscripten_type=pyodide"
