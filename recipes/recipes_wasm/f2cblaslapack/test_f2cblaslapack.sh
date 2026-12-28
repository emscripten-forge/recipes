#!/bin/bash
set -eux

export PKG_CONFIG_PATH="$PREFIX/lib/pkgconfig"

emcc test_f2cblaslapack.c -o test_f2cblaslapack.js \
  -sEXIT_RUNTIME=1 \
  -sALLOW_MEMORY_GROWTH=1 \
  $(pkg-config --cflags f2clapack) \
  $(pkg-config --static --libs f2clapack)

node test_f2cblaslapack.js
