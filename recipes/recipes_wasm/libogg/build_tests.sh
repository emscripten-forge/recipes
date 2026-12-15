#!/bin/bash
set -euo pipefail

emcc -I"${PREFIX}/include" tests/test_ogg.c "${PREFIX}/lib/libogg.a" -o test_ogg.js
node test_ogg.js
