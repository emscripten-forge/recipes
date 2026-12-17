#!/bin/bash
set -euo pipefail

autoreconf -fi

emconfigure ./configure \
  --prefix="${PREFIX}" \
  --host="${HOST}" \
  --disable-shared \
  --enable-static \
  --disable-dependency-tracking

emmake make -j"${CPU_COUNT:-1}"
emmake make install

# Relocatable pkg-config file
sed -i -e 's|^prefix=.*|prefix=${pcfiledir}/../..|' \
  -e 's|^exec_prefix=.*|exec_prefix=${prefix}|' \
  -e 's|^libdir=.*|libdir=${exec_prefix}/lib|' \
  -e 's|^includedir=.*|includedir=${prefix}/include|' \
  "${PREFIX}/lib/pkgconfig/ogg.pc"

find "${PREFIX}" -name '*.la' -delete
