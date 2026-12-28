#!/bin/bash
set -euo pipefail

# Git checkout: pin the version (no .git describe) and skip autogen.sh, which downloads
# the DNN model that this non-DNN build does not use.
printf 'AUTO_UPDATE=no\nPACKAGE_VERSION="%s"\n' "${PKG_VERSION}" > package_version
autoreconf -fi

emconfigure ./configure \
  --prefix="${PREFIX}" \
  --host="${HOST}" \
  --disable-shared \
  --enable-static \
  --disable-dependency-tracking \
  --disable-asm \
  --disable-rtcd \
  --disable-intrinsics \
  --disable-doc \
  --disable-extra-programs \
  --disable-hardening

emmake make -j"${CPU_COUNT:-1}"
emmake make install

# Relocatable pkg-config file
sed -i -e 's|^prefix=.*|prefix=${pcfiledir}/../..|' \
  -e 's|^exec_prefix=.*|exec_prefix=${prefix}|' \
  -e 's|^libdir=.*|libdir=${exec_prefix}/lib|' \
  -e 's|^includedir=.*|includedir=${prefix}/include|' \
  "${PREFIX}/lib/pkgconfig/opus.pc"

find "${PREFIX}" -name '*.la' -delete
