#!/bin/bash
set -eux

# The upstream makefile includes PETSc's build-time configuration just to
# obtain CC/COPTFLAGS/AR. That file does not exist here, and everything it
# would provide is passed explicitly below.
sed -i '/^include \${PETSC_DIR}/d' makefile

make -j"${CPU_COUNT}" CC=emcc AR=emar RANLIB=emranlib COPTFLAGS="-O2" \
     blas_lib lapack_lib

mkdir -p "$PREFIX/lib" "$PREFIX/lib/pkgconfig"
cp libf2cblas.a libf2clapack.a "$PREFIX/lib/"

# Mirror the pkg-config layout of libblas-static / liblapack-static so that
# pkg-config --static resolves the pair.
cat > "$PREFIX/lib/pkgconfig/f2cblas.pc" <<'EOF'
prefix=${pcfiledir}/../..
libdir=${prefix}/lib
includedir=${prefix}/include

Name: F2CBLAS
Description: BLAS in C (f2c translation, as bundled by PETSc)
Version: 3.8.0.q2
URL: https://petsc.org/
Libs: -L${libdir} -lf2cblas
EOF

cat > "$PREFIX/lib/pkgconfig/f2clapack.pc" <<'EOF'
prefix=${pcfiledir}/../..
libdir=${prefix}/lib
includedir=${prefix}/include

Name: F2CLAPACK
Description: LAPACK in C (f2c translation, as bundled by PETSc)
Version: 3.8.0.q2
URL: https://petsc.org/
Libs: -L${libdir} -lf2clapack
Requires.private: f2cblas
EOF
