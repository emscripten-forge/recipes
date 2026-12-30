#!/bin/bash
set -euxo pipefail

# libgmsh.so is a SIDE_MODULE loaded by gmsh.py through ctypes; OCCT is
# linked statically into it. No GUI, OpenMP, MPI or external solvers.
cmake -S . -B build -G Ninja ${CMAKE_ARGS} \
    -DCMAKE_BUILD_TYPE=Release \
    -DENABLE_BUILD_SHARED=ON \
    -DENABLE_BUILD_DYNAMIC=OFF \
    -DENABLE_FLTK=OFF \
    -DENABLE_OPENMP=OFF \
    -DENABLE_MPI=OFF \
    -DENABLE_OCC=ON \
    -DENABLE_OCC_CAF=ON \
    -DENABLE_OCC_STATIC=ON \
    -DENABLE_BLAS_LAPACK=OFF \
    -DENABLE_GMP=OFF \
    -DENABLE_CAIRO=OFF \
    -DENABLE_MED=OFF \
    -DENABLE_CGNS=OFF \
    -DENABLE_ONELAB=OFF \
    -DENABLE_MPEG_ENCODE=OFF \
    -DENABLE_TESTS=OFF \
    -DENABLE_PACKAGE_STRIP=OFF \
    -DCASROOT=${PREFIX}

ninja -C build -j${CPU_COUNT}
ninja -C build install

# gmsh installs its Python API next to the library; move it into site-packages
# (gmsh.py then finds ../../libgmsh.so)
mv ${PREFIX}/lib/gmsh.py ${PREFIX}/lib/gmsh-*.dist-info ${SP_DIR}/
rm -f ${PREFIX}/lib/gmsh.jl
