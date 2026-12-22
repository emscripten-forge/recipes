#!/bin/bash
set -euxo pipefail

libtool --version
libtoolize --version

# libtoolize copies the m4 macro installed by this package into projects that
# use autoreconf.  It must generate the emscripten 6x shared-library support.
grep -q 'emscripten\*)' "${PREFIX}/share/aclocal/libtool.m4"
if grep -q -- '-sSIDE_MODULE=2' "${PREFIX}/share/aclocal/libtool.m4"; then
  echo "libtool.m4 still uses the old emscripten side-module flags" >&2
  exit 1
fi

# The link-as-needed patch from the conda-forge feedstock must be part of the
# installed libtool script (generated from build-aux/ltmain.in).
grep -q 'as_needed_flag' "${PREFIX}/bin/libtool"

WORK=$(mktemp -d)
trap 'rm -rf "${WORK}"' EXIT
cd "${WORK}"

mkdir project
cd project
printf 'AC_INIT([smoke], [1.0])\nLT_INIT\nAC_OUTPUT\n' > configure.ac
libtoolize --copy --force
grep -q 'as_needed_flag' ltmain.sh

cat > hello.c <<'C_EOF'
int hello(void) { return 42; }
C_EOF
cat > hello.cc <<'CXX_EOF'
int hello_cxx() { return 42; }
CXX_EOF

libtool --tag=CC --mode=compile "${CC}" -c hello.c -o hello.lo
libtool --tag=CC --mode=link "${CC}" -rpath "${WORK}" -o libhello.la hello.lo
test -f hello.lo
test -f libhello.la
test -f .libs/libhello.a

libtool --tag=CXX --mode=compile "${CXX}" -c hello.cc -o hello-cxx.lo
libtool --tag=CXX --mode=link "${CXX}" -shared -o libhello-cxx.la hello-cxx.lo
test -f hello-cxx.lo
test -f libhello-cxx.la
