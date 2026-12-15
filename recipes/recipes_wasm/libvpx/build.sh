#!/bin/bash
set -euo pipefail

export CFLAGS="${CFLAGS:-} ${EM_FORGE_SIDE_MODULE_CFLAGS:-}"
export CXXFLAGS="${CXXFLAGS:-} ${EM_FORGE_SIDE_MODULE_CFLAGS:-}"
export LDFLAGS="${LDFLAGS:-} ${EM_FORGE_SIDE_MODULE_LDFLAGS:-}"

# The generic-gnu target has no assembly path, so no yasm/nasm is needed.
# CC/CXX/AR come from the emscripten activation (emcc/em++/emar).
./configure \
    --target=generic-gnu \
    --disable-multithread \
    --disable-runtime-cpu-detect \
    --disable-install-docs \
    --disable-install-bins \
    --disable-install-srcs \
    --disable-examples \
    --disable-tools \
    --disable-docs \
    --disable-unit-tests \
    --enable-vp8 \
    --enable-vp9 \
    --enable-vp9-highbitdepth \
    --enable-pic \
    --enable-static \
    --disable-shared \
    --prefix="${PREFIX}"

# llvm-strip produces malformed wasm archives; HAVE_GNU_STRIP=no makes the
# makefile copy libvpx_g.a to libvpx.a instead of stripping it.
make -j"${CPU_COUNT}" HAVE_GNU_STRIP=no
make install

# Make the pkg-config file relocatable
sed -i 's|^prefix=.*|prefix=${pcfiledir}/../..|' "${PREFIX}/lib/pkgconfig/vpx.pc"
sed -i 's|^libdir=.*|libdir=${prefix}/lib|' "${PREFIX}/lib/pkgconfig/vpx.pc"
sed -i 's|^includedir=.*|includedir=${prefix}/include|' "${PREFIX}/lib/pkgconfig/vpx.pc"
