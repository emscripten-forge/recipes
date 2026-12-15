#!/bin/bash
set -euo pipefail

# Compile and run a small program against the installed static library.
emcc test_vpx.c \
  -I"${PREFIX}/include" \
  -L"${PREFIX}/lib" \
  -lvpx -lm \
  -o test_vpx.js

node test_vpx.js
