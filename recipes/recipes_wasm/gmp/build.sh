#!/bin/bash

# Regenerate configure with the emscripten shared-library support from the
# patched libtool.m4 installed by the libtool recipe.
libtoolize -f -c -i
autoreconf -fi

# the workflow in the gmp makefile is to
# first compile some "generator" programs
# and then run them to generate some source files.
# Since these "generator" programs are binaries,
# they will be wasm / js binaries when compiling
# with emscripten. Therefore, we need to run them
# with node instead of executing them directly.
filename=Makefile.in
sed -i.bak 's#\./gen-#node ./gen-#g' "$filename"

if [[ "${target_platform}" == "emscripten-wasm64" ]]; then
    host=wasm64-unknown-emscripten
else
    host=wasm32-unknown-emscripten
fi

CC_FOR_BUILD=emcc CPP_FOR_BUILD=emcc HOST_CC=emcc emconfigure ./configure \
    CFLAGS="$CFLAGS -fPIC" \
    --prefix=${PREFIX} \
    --disable-assembly \
    --enable-cxx \
    --enable-shared \
    --enable-static \
    --host=$host

emmake make -j${CPU_COUNT}
emmake make install
