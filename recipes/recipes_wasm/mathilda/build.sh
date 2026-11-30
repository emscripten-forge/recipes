#!/bin/bash

sed -i.bak 's/-std=c99/-std=gnu99/' makefile
sed -i.bak 's/-Werror=unused-function/-DFE_OVERFLOW=0/' makefile
sed -i.bak 's/-Wl,--no-undefined//' makefile
sed -i.bak 's/-lreadline/-lreadline -lncurses/' makefile

export PKG_CONFIG_PATH="${PREFIX}/lib/pkgconfig:${PKG_CONFIG_PATH:-}"

MATHILDA_MAKE_FLAGS="CC=emcc SYSTEM_PREFIX=\"$PREFIX\" PREFIX=\"$PREFIX\" USE_READLINE=0 USE_THREADS=0"

eval make -j${CPU_COUNT} $MATHILDA_MAKE_FLAGS all
eval make $MATHILDA_MAKE_FLAGS install

rm -f "$PREFIX"/lib/libmathilda*.so*
