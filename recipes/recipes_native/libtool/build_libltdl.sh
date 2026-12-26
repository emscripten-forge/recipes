#!/bin/bash
set -euxo pipefail

cd libltdl

# See build_libtool.sh: the source patches update m4/libtool.m4, but the
# tarball's generated autotools files are the ones we want to use.
touch aclocal.m4 configure config-h.in Makefile.in \
  ../aclocal.m4 ../configure ../config-h.in ../Makefile.in ../gnulib-tests/Makefile.in

./configure --prefix="${PREFIX}" --enable-ltdl-install --disable-static
make -j"${CPU_COUNT:-2}"
make install
