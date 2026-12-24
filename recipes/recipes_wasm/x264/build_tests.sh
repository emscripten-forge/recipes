#!/bin/bash
set -euo pipefail

# Link against the installed static library and encode one frame.
emcc test_x264.c \
  -I"${PREFIX}/include" \
  -L"${PREFIX}/lib" \
  -lx264 -lm \
  -o test_x264.js

node test_x264.js
