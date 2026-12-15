#!/bin/bash
set -euo pipefail

emcc -I"${PREFIX}/include" tests/test_opus.c "${PREFIX}/lib/libopus.a" -lm -o test_opus.js
node test_opus.js
