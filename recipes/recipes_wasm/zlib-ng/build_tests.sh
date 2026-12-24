#!/bin/bash
set -ex

export CFLAGS="$CFLAGS $EM_FORGE_CFLAGS_BASE -I${PREFIX}/include"
export LDFLAGS="$LDFLAGS $EM_FORGE_LDFLAGS_BASE"

emcc $CFLAGS tests/test_zlib_compat.c $PREFIX/lib/libz.a $LDFLAGS -o test_zlib_compat.js
node test_zlib_compat.js
