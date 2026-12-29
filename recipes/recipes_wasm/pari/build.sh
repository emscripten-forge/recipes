#!/usr/bin/env bash
set -euxo pipefail

export CPPFLAGS="-I${PREFIX}/include"
export LDFLAGS="${LDFLAGS} -L${PREFIX}/lib"
export CXXFLAGS="${CXXFLAGS:-} -std=c++11"

emconfigure ./Configure \
    --host=${HOST} \
    --prefix="${PREFIX}" \
    --disable-mmap \
    --with-gmp="${PREFIX}" \
    --with-readline-lib="${PREFIX}/lib/libreadline.a" \
    --with-readline-include="${PREFIX}/include/readline" \
    --with-ncurses-lib="${PREFIX}/lib/libncurses.a" \
    --static \
    --graphic=none

cd Oemscripten-wasm*

# The generated Makefile hard-codes RANLIB=ranlib, which can't index wasm objects
emmake make all -j${CPU_COUNT:-4} RANLIB=emranlib
emmake make install RANLIB=emranlib

cp gp-sta.js "${PREFIX}/bin/"
cp gp-sta.wasm "${PREFIX}/bin/"

# Link the shared library from the static archive.  PARI links its own
# objects into libpari.a; building the shared library afterwards gives the
# wasm dynamic linker one copy of PARI's internal static state instead of
# embedding an independent copy in every extension module.
em++ -shared -fPIC -fwasm-exceptions \
    -Wl,--whole-archive "${PREFIX}/lib/libpari.a" -Wl,--no-whole-archive \
    -L"${PREFIX}/lib" -lgmp -lreadline -lncurses -lm \
    -Wl,-rpath,/lib \
    -o "${PREFIX}/lib/libpari.so"
