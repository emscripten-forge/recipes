#!/bin/bash
set -euxo pipefail

export HELP2MAN=$(command -v true)
export M4=m4

# Write tool names without the build prefix into the generated libtool
# script, so that the installed commands are looked up through PATH.
export AR=$(basename "${AR:-ar}")
export AS=$(basename "${AS:-as}")
export STRIP=$(basename "${STRIP:-strip}")
export RANLIB=$(basename "${RANLIB:-ranlib}")
export LTCC=$(basename "${CC:-cc}")
export LD=$(basename "${LD:-ld}")
export CC=$(basename "${CC:-cc}")
export NM=$(basename "${NM:-nm}")

if [[ "${target_platform}" == linux* ]]; then
  export OBJDUMP=$(basename "${OBJDUMP:-objdump}")
else
  export LIPO=$(basename "${LIPO:-lipo}")
  export NMEDIT=$(basename "${NMEDIT:-nmedit}")
  export OTOOL=$(basename "${OTOOL:-otool}")
fi

# The source patches update m4/libtool.m4, which makes make think that the
# tarball's generated autotools files are stale.  Regenerating them would use
# the versioned aclocal-1.17 of the release tarball, which the build
# environment's automake does not provide.  The generated files in the
# tarball are correct; only build-aux/ltmain.sh is regenerated, from the
# patched ltmain.in, by the normal make rules.
touch aclocal.m4 configure config-h.in \
  gnulib-tests/Makefile.in Makefile.in \
  libltdl/aclocal.m4 libltdl/configure libltdl/config-h.in libltdl/Makefile.in

./configure --prefix="${PREFIX}" --disable-ltdl-install

make -j"${CPU_COUNT:-2}"
make install
