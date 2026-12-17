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

# pkg-config files, matching the layout of libblas-static / liblapack-static so
# that pkg-config --static resolves the pair. The version comes from the recipe
# via PKG_VERSION, never a literal.
write_pc() {
  local lib=$1 name=$2 kind=$3 requires=${4:-}
  cat > "$PREFIX/lib/pkgconfig/${lib}.pc" <<EOF
prefix=\${pcfiledir}/../..
libdir=\${prefix}/lib
includedir=\${prefix}/include

Name: ${name}
Description: ${kind} in C (f2c translation, as bundled by PETSc)
Version: ${PKG_VERSION}
URL: https://petsc.org/
Libs: -L\${libdir} -l${lib}
EOF
  if [ -n "$requires" ]; then
    echo "Requires.private: ${requires}" >> "$PREFIX/lib/pkgconfig/${lib}.pc"
  fi
}

write_pc f2cblas F2CBLAS BLAS
write_pc f2clapack F2CLAPACK LAPACK f2cblas
