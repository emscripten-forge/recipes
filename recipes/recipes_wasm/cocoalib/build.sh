#!/usr/bin/env bash
set -euxo pipefail

CPPFLAGS="-I${PREFIX}/include" \
LDFLAGS="-L${PREFIX}/lib" \
emconfigure ./configure \
    --with-libgmp="${PREFIX}/lib/libgmp.a" \
    --only-cocoalib \
    --prefix="${PREFIX}"

emmake make library -j8
emmake make install

# Remove symlinks
rm -rf "${PREFIX}/include/CoCoA"
mv ${PREFIX}/include/CoCoA-* ${PREFIX}/include/CoCoA
rm $PREFIX/lib/libcocoa.a
mv $PREFIX/lib/libcocoa-*.a $PREFIX/lib/libcocoa.a