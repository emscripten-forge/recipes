#!/usr/bin/env bash
set -euo pipefail

# Compile a small program against the installed shared library, using the
# flags from the pkg-config file, and run it under Node.
# geogram's file readers (LineInput) keep a 64 KiB line buffer on the stack,
# so programs need more than the 64 KiB default Emscripten stack.
CFLAGS_GEOGRAM=$(sed -n 's/^Cflags: //p' "${PREFIX}/lib/pkgconfig/geogram1.pc" | sed "s|\${includedir}|${PREFIX}/include/geogram1|")

em++ -std=c++17 tests/test_geogram.cpp -o test_geogram.js \
    ${CFLAGS_GEOGRAM} -L"${PREFIX}/lib" -lgeogram \
    -sALLOW_MEMORY_GROWTH=1 \
    -sSTACK_SIZE=1MB

# node loads the shared libgeogram.so from next to the test binary
cp "${PREFIX}/lib/libgeogram.so" .

echo "Running test..."
node test_geogram.js
