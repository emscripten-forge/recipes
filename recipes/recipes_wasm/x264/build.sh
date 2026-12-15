#!/bin/bash
set -euo pipefail

export CFLAGS="${CFLAGS:-} ${EM_FORGE_SIDE_MODULE_CFLAGS:-}"
export LDFLAGS="${LDFLAGS:-} ${EM_FORGE_SIDE_MODULE_LDFLAGS:-}"

# x264's config.sub does not know the emscripten triplets, and its configure
# would die with "Unknown system". Reuse the linux system branch (SYS=LINUX)
# while keeping the wasm CPU so ARCH_WASM32/ARCH_WASM64 is defined and no x86
# code paths are enabled.
case "${HOST:-}" in
  wasm64-*) HOST_TRIPLET=wasm64-unknown-linux-gnu ;;
  *)        HOST_TRIPLET=wasm32-unknown-linux-gnu ;;
esac

# x264's configure only honours $CC/$AR/$RANLIB from the environment; there is
# no --cc option. --disable-asm removes the nasm/gas dependency entirely.
CC="${CC:-emcc}" AR="${AR:-emar}" RANLIB="${RANLIB:-emranlib}" \
  ./configure \
    --prefix="${PREFIX}" \
    --host="${HOST_TRIPLET}" \
    --disable-cli \
    --disable-asm \
    --disable-opencl \
    --disable-thread \
    --disable-lavf \
    --disable-swscale \
    --disable-bashcompletion \
    --enable-static \
    --enable-pic \
    --bit-depth=8

make -j"${CPU_COUNT:-1}"
make install

# Make the pkg-config file relocatable.
sed -i -e 's|^prefix=.*|prefix=${pcfiledir}/../..|' \
  -e 's|^exec_prefix=.*|exec_prefix=${prefix}|' \
  -e 's|^libdir=.*|libdir=${exec_prefix}/lib|' \
  -e 's|^includedir=.*|includedir=${prefix}/include|' \
  -e 's|-L[^ ]*/lib|-L${libdir}|g' \
  -e 's|^Cflags: -I[^ ]*|Cflags: -I${includedir}|' \
  "${PREFIX}/lib/pkgconfig/x264.pc"
