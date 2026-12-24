#!/bin/bash
set -euo pipefail

autoreconf -fi

# Update config.sub/config.guess so wasm32/wasm64-unknown-emscripten is recognized
cp "${BUILD_PREFIX}/share/gnuconfig/config.sub" "${BUILD_PREFIX}/share/gnuconfig/config.guess" .

export PKG_CONFIG_PATH="${PREFIX}/lib/pkgconfig${PKG_CONFIG_PATH:+:${PKG_CONFIG_PATH}}"
export CPPFLAGS="${CPPFLAGS:-} -I${PREFIX}/include"
export LDFLAGS="${LDFLAGS:-} -L${PREFIX}/lib"

emconfigure ./configure \
  --prefix="${PREFIX}" \
  --host="${HOST}" \
  --disable-shared \
  --enable-static \
  --disable-dependency-tracking \
  --disable-docs \
  --disable-examples \
  --with-ogg="${PREFIX}"

emmake make -j"${CPU_COUNT:-1}"
emmake make install

# Relocatable pkg-config files
sed -i -e 's|^prefix=.*|prefix=${pcfiledir}/../..|' \
  -e 's|^exec_prefix=.*|exec_prefix=${prefix}|' \
  -e 's|^libdir=.*|libdir=${exec_prefix}/lib|' \
  -e 's|^includedir=.*|includedir=${prefix}/include|' \
  "${PREFIX}/lib/pkgconfig/"*.pc

find "${PREFIX}" -name '*.la' -delete
