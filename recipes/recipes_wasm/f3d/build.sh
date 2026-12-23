#!/bin/bash
set -euo pipefail

bash "${RECIPE_DIR}/configure.sh"
emmake ninja -C build -j "${CPU_COUNT:-4}" libf3d

mkdir -p "${PREFIX}/lib" "${PREFIX}/include/f3d"
cp build/lib/*.a "${PREFIX}/lib/"
cp library/public/*.h "${PREFIX}/include/f3d/"
cp build/library/public/export.h build/library/public/options.h "${PREFIX}/include/f3d/"
