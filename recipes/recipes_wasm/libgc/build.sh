#!/usr/bin/env bash
set -euxo pipefail

export CPPFLAGS="-I${PREFIX}/include"
export LDFLAGS="-L${PREFIX}/lib"
export CFLAGS="-O2 -I${PREFIX}/include"
export CXXFLAGS="-O2 -I${PREFIX}/include -std=c++11"

emconfigure ./configure \
    --build=i686-pc-linux-gnu \
    --host=${HOST} \
    --disable-shared \
    --enable-static \
    --disable-threads \
    --disable-emscripten-asyncify \
    --enable-cplusplus \
    --prefix="${PREFIX}"

emmake make -j8
emmake make install
