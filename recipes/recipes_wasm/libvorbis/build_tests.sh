#!/bin/bash
set -euo pipefail

emcc -I"${PREFIX}/include" tests/test_vorbis.c \
  "${PREFIX}/lib/libvorbisenc.a" "${PREFIX}/lib/libvorbis.a" "${PREFIX}/lib/libogg.a" -lm \
  -o test_vorbis.js
node test_vorbis.js
