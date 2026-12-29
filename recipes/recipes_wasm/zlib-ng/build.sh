#!/bin/bash
set -ex

# Native zlib-ng: shared side module and static library.
# Compat (zlib API): static library only.
if [ "$ZLIB_COMPAT" = "ON" ]; then
    BUILD_SHARED=OFF
else
    BUILD_SHARED=""
fi

# Runtime CPU detection does not apply to WebAssembly. SIMD128 comes from
# emscripten-forge's baseline flags.
emcmake cmake ${CMAKE_ARGS} -S . -B build \
    -GNinja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_PREFIX_PATH=$PREFIX \
    -DCMAKE_INSTALL_PREFIX=$PREFIX \
    -DCMAKE_INSTALL_LIBDIR=lib \
    -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
    ${BUILD_SHARED:+-DBUILD_SHARED_LIBS=$BUILD_SHARED} \
    -DZLIB_COMPAT=$ZLIB_COMPAT \
    -DBUILD_TESTING=OFF \
    -DWITH_GTEST=OFF \
    -DWITH_RUNTIME_CPU_DETECTION=OFF

ninja -C build -v
ninja -C build install

# Unversioned side module, as in the zlib recipe.
if [ "$ZLIB_COMPAT" = "OFF" ]; then
    cp "$(readlink -f $PREFIX/lib/libz-ng.so)" libz-ng.so.tmp
    rm -f $PREFIX/lib/libz-ng.so*
    mv libz-ng.so.tmp $PREFIX/lib/libz-ng.so
fi
