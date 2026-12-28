#!/bin/bash

set -eux

cp $BUILD_PREFIX/share/gnuconfig/config.* .

for precision in double single; do
  extra_flags=""
  if [ "$precision" = single ]; then
    extra_flags="--enable-single"
  fi

  mkdir -p build-$precision
  pushd build-$precision
  emconfigure ../configure \
    CFLAGS="-O3 -fPIC" \
    --prefix=$PREFIX \
    --disable-shared \
    --disable-fortran \
    --disable-doc \
    $extra_flags
  emmake make -j${CPU_COUNT}
  emmake make install
  popd
done
