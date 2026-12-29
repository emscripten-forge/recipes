#!/usr/bin/env bash

set -euo pipefail

# The compiler activation script may contain the literal placeholder
# "$BUILD_PREFIX". Emscripten wrappers use these variables to launch
# emcc/emar, so replace it with the actual build environment path.
export EMSDK_PYTHON="${BUILD_PREFIX}/bin/python3"
export PYTHON="${BUILD_PREFIX}/bin/python3"

# rattler's target-platform variable collides with FFmpeg's internal
# Makefile variable of the same name.
unset SUBDIR

export CFLAGS="-I${PREFIX}/include ${CFLAGS:-}"
export LDFLAGS="-L${PREFIX}/lib ${LDFLAGS:-}"

# Host static dependencies ship non-relocatable pkg-config files.
for pc in aom.pc libwebp.pc libwebpmux.pc libsharpyuv.pc vpx.pc x264.pc opus.pc ogg.pc vorbis.pc vorbisenc.pc; do
  if [ -f "${PREFIX}/lib/pkgconfig/${pc}" ]; then
    sed -i -e 's|^prefix=.*|prefix=${pcfiledir}/../..|' \
      -e 's|^exec_prefix=.*|exec_prefix=${prefix}|' \
      -e 's|^libdir=.*|libdir=${prefix}/lib|' \
      -e 's|^includedir=.*|includedir=${prefix}/include|' \
      -e "s|-L${PREFIX}/lib|-L\${libdir}|g" \
      "${PREFIX}/lib/pkgconfig/${pc}"
  fi
done
export PKG_CONFIG_PATH="${PREFIX}/lib/pkgconfig${PKG_CONFIG_PATH:+:${PKG_CONFIG_PATH}}"

# llvm-nm avoids the broken packaged emnm Python launcher.
./configure \
  --prefix="${PREFIX}" \
  --target-os=none --arch=x86_32 --enable-cross-compile \
  --disable-asm --disable-stripping --disable-programs \
  --disable-doc --disable-debug --disable-runtime-cpudetect \
  --disable-autodetect --disable-pthreads --disable-w32threads \
  --disable-os2threads --disable-ffplay --disable-network \
  --enable-static --disable-shared \
  --enable-gpl --enable-version3 \
  --nm=llvm-nm --ar=emar --ranlib=emranlib \
  --cc=emcc --cxx=em++ --objcc=emcc --dep-cc=emcc \
  --enable-avcodec --enable-avformat --enable-avutil \
  --enable-swscale --enable-swresample \
  --enable-avfilter --enable-avdevice \
  --enable-libaom \
  --enable-libx264 \
  --enable-libvpx \
  --enable-libwebp \
  --enable-libopus \
  --enable-libvorbis \
  --pkg-config-flags=--static \
  --enable-protocol=file

make -j"${CPU_COUNT:-4}"
make install

mkdir -p "${PREFIX}/lib/cmake/FFmpeg"
cp "${RECIPE_DIR}/cmake/FFmpegConfig.cmake" "${PREFIX}/lib/cmake/FFmpeg/"

# FFmpeg writes its build-time prefix into pkg-config files. Make them
# relocatable after packaging.
sed -i -e 's|^prefix=.*|prefix=${pcfiledir}/../..|' \
  -e 's|^libdir=.*|libdir=${prefix}/lib|' \
  -e 's|^includedir=.*|includedir=${prefix}/include|' \
  -e "s|-L${PREFIX}/lib|-L\${libdir}|g" \
  "${PREFIX}/lib/pkgconfig/"*.pc
# Static codec libraries linked into libavcodec are referenced by absolute
# build-prefix paths if pkg-config emitted any; keep only -l flags.
sed -i -e "s|${PREFIX}/lib/||g" "${PREFIX}/lib/pkgconfig/"*.pc
find "${PREFIX}" -name '*.la' -delete
