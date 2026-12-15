#!/bin/bash

mkdir bld
cd bld

cmake .. -GNinja \
  -DCMAKE_INSTALL_PREFIX=${PREFIX} \
  -DWEBP_BUILD_CWEBP=OFF \
  -DWEBP_BUILD_DWEBP=OFF \
  -DWEBP_BUILD_VWEBP=OFF \
  -DWEBP_BUILD_GIF2WEBP=OFF \
  -DWEBP_BUILD_IMG2WEBP=OFF \
  -DWEBP_BUILD_WEBPINFO=OFF \
  -DWEBP_BUILD_WEBPINFO=OFF \
  -DWEBP_BUILD_WEBPMUX=OFF \
  -DWEBP_BUILD_EXTRAS=OFF \
  -DWEBP_USE_THREAD=OFF

ninja
ninja install

# Make pkg-config files relocatable.
sed -i -e 's|^prefix=.*|prefix=${pcfiledir}/../..|' \
  -e 's|^exec_prefix=.*|exec_prefix=${prefix}|' \
  -e 's|^libdir=.*|libdir=${exec_prefix}/lib|' \
  "${PREFIX}/lib/pkgconfig/"*.pc
# Headers are installed under include/webp; expose include so webp/*.h resolves.
sed -i -e 's|^includedir=.*|includedir=${prefix}/include|' \
  "${PREFIX}/lib/pkgconfig/"*.pc

# cmake invoked without the emscripten toolchain detects host pointer size;
# fix the exported version check for 64-bit wasm.
if [ "${HOST:-}" = "wasm64-unknown-emscripten" ]; then
  sed -i 's/"4"/"8"/g' "${PREFIX}/share/WebP/cmake/WebPConfigVersion.cmake"
fi
