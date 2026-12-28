#!/bin/bash
set -e

# TetGen (AGPL-3.0), Triangle and HLBFGS (non-commercial only) are turned off
# to keep the package under permissive licenses. The legacy numerics
# (ARPACK/SuperLU copies) and the graphics/viewer parts are not needed for
# the library.
mkdir _build && cd _build
emcmake cmake .. -GNinja ${CMAKE_ARGS} \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX=$PREFIX \
  -DCMAKE_PREFIX_PATH=$PREFIX \
  -DCMAKE_INSTALL_LIBDIR=lib \
  -DVORPALINE_PLATFORM=Emscripten-clang \
  -DGEOGRAM_LIB_ONLY=ON \
  -DGEOGRAM_WITH_GRAPHICS=OFF \
  -DGEOGRAM_WITH_LEGACY_NUMERICS=OFF \
  -DGEOGRAM_WITH_TETGEN=OFF \
  -DGEOGRAM_WITH_TRIANGLE=OFF \
  -DGEOGRAM_WITH_HLBFGS=OFF \
  -DGEOGRAM_WITH_TBB=OFF \
  -DVORPALINE_BUILD_DYNAMIC=ON \
  -DCMAKE_POSITION_INDEPENDENT_CODE=ON
ninja install

# the (empty) doc install tree is not useful here
rm -rf $PREFIX/doc

# Headers of the disabled third-party parts are installed regardless; drop
# them (and their wrappers) so that nothing under their licenses is shipped.
GEO_INC=$PREFIX/include/geogram1/geogram
rm -rf $GEO_INC/third_party/tetgen $GEO_INC/third_party/triangle $GEO_INC/third_party/HLBFGS
rm -f $GEO_INC/delaunay/delaunay_tetgen.h $GEO_INC/delaunay/delaunay_triangle.h
