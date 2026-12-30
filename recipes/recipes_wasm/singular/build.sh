#!/usr/bin/env bash
set -euxo pipefail

export PKG_CONFIG_PATH="${PREFIX}/lib/pkgconfig"

cp -r "${RECIPE_DIR}/wasm_patch.c" "./"
emcc -c wasm_patch.c -o wasm_patch.o

# The SINGULAR_MODULES is obtained from "configure.ac", with "python", "pyobject", "systhreads", "machinelearning", "Order" removed
SINGULAR_MODULES="bigintm syzextra gfanlib customstd staticdemo subsets freealgebra partialgb gitfan interval cohomo loctriv sispasm singmathic"
MODULES_CSV="${SINGULAR_MODULES// /,}"

emconfigure ./configure \
    CPPFLAGS="-I${PWD}" \
    ac_cv_func_qsort_r=no \
    --build=${BUILD} \
    --host=${HOST} \
    --disable-shared \
    --enable-static \
    --without-pic \
    --without-readline \
    --enable-p-procs-static \
    --disable-p-procs-dynamic \
    --enable-gfanlib \
    --disable-polymake \
    --disable-pthreads \
    --enable-staticdemo-module \
    --enable-bigintm-module \
    --with-gmp="${PREFIX}" \
    GMP_LIBS="-L${PREFIX}/lib -lgmp" \
    --with-mpfr="${PREFIX}" \
    --with-flint="${PREFIX}" \
    --with-cdd="${PREFIX}" \
    --with-ntl="${PREFIX}" \
    --with-normaliz="${PREFIX}" \
    --with-mathicgb="${PREFIX}" \
    MATHICGB_CFLAGS="-I${PREFIX}/include" \
    MATHICGB_LIBS="-L${PREFIX}/lib -lmathicgb -lmathic -lmemtailor" \
    --with-mathicgb=yes \
    --with-builtinmodules=$MODULES_CSV \
    PTHREAD_CFLAGS="" \
    PTHREAD_LIBS="" \
    CXX="em++" \
    CC="emcc" \
    CXXFLAGS="-D_GNU_SOURCE -std=c++14 -I${PREFIX}/include -I${PREFIX}/include/flint -I${PREFIX}/include/cddlib -I${PWD}" \
    CFLAGS="-D_GNU_SOURCE -I${PREFIX}/include -I${PREFIX}/include/flint -I${PREFIX}/include/cddlib -I${PWD}" \
    LDFLAGS="-L${PREFIX}/lib -s TOTAL_STACK=32mb -s INITIAL_MEMORY=512mb -s ALLOW_MEMORY_GROWTH=1 -s MAXIMUM_MEMORY=4gb -s FORCE_FILESYSTEM=1 -Wl,--allow-multiple-definition -s JSPI=1" \
    --prefix="${PREFIX}"

# sed -i.bak works with both GNU and BSD sed
find . -type f -name "Makefile" -exec sed -i.bak 's/[[:space:]]*-[pP]thread//g' {} +
find . -type f -name "Makefile" -exec sed -i.bak 's/-Wl,-rpath,[^ ]*//g' {} +
find . -type f -name "libtool" -exec sed -i.bak 's/^hardcode_libdir_flag_spec=.*/hardcode_libdir_flag_spec=""/g' {} +
find . -type f -name "libtool" -exec sed -i.bak 's/^runpath_var=.*/runpath_var=""/g' {} +
sed -i.bak 's/systhreads//g' Singular/dyn_modules/Makefile

sed -i.bak 's/Singular_LDADD =/Singular_LDADD = ..\/wasm_patch.o/g' Singular/Makefile

emmake make -j${CPU_COUNT}
emmake make install

cp Singular/all.lib Singular/LIB/

# make install puts the program at bin/Singular; it is installed as
# bin/Singular.js below, and bin/Singular would clash with the bin/singular
# directory of the web frontend on case-insensitive file systems
rm -f "${PREFIX}/bin/Singular"
mkdir -p "${PREFIX}/bin/singular"
cp Singular/Singular "${PREFIX}/bin/Singular.js"
cp Singular/Singular.wasm "${PREFIX}/bin/"

EMSCRIPTEN_DIR="$(dirname "$(readlink -f "$(command -v emcc)")")"
python3 "${EMSCRIPTEN_DIR}/tools/file_packager.py" \
  "${PREFIX}/bin/Singular.data" \
  --preload "${SRC_DIR}/Singular/LIB@/LIB" \
  --preload "${SRC_DIR}/doc@/info" \
  --js-output="${PREFIX}/bin/Singular.data.js"

cp -r "web"/* "${PREFIX}/bin/singular/"
cp "${PREFIX}/bin/Singular.js" "${PREFIX}/bin/singular/Singular.js"
cp "${PREFIX}/bin/Singular.wasm" "${PREFIX}/bin/singular/Singular.wasm"
cp "${PREFIX}/bin/Singular.data" "${PREFIX}/bin/singular/Singular.data"
cp "${PREFIX}/bin/Singular.data.js" "${PREFIX}/bin/singular/Singular.data.js"

# Manual for `help` (singular.info, singular.idx), built from doc/ without
# running the examples. libparse runs under node; the trailing "1;" lets perl
# load its output when the last help checksum is 0.
emmake make -C Singular libparse LDFLAGS="-L${PREFIX}/lib -sNODERAWFS=1"
printf '#!/bin/sh\nnode "%s/Singular/libparse" "$@" && echo "1;"\n' "${SRC_DIR}" > Singular/libparse-node
chmod +x Singular/libparse-node
make -C doc -f Makefile-docbuild singular.idx LIBPARSE="${SRC_DIR}/Singular/libparse-node" \
  DOC2TEX_EXAMPLE_EXCLUSIONS=-no_ex TEXI2HTML_OPTS="-init_file t2h_singular.init -short_ext -subdir html"
mkdir -p "${PREFIX}/share/info" "${PREFIX}/share/singular"
cp doc/singular.info "${PREFIX}/share/info/"
cp doc/singular.idx "${PREFIX}/share/singular/"

# Link the shared library from the static archives.  Every extension module
# of passagemath-singular otherwise embeds its own static copy of libSingular,
# including its global interpreter state (sArithBase, si_opt_*, currRing, ...),
# so siInit() run from one extension module leaves another module's copy
# uninitialized.  A single shared library gives all extension modules the
# same copy of Singular's state.
em++ -shared -fPIC -fwasm-exceptions \
    -Wl,--allow-multiple-definition \
    -Wl,--whole-archive \
    "${PREFIX}/lib/libSingular.a" \
    "${PREFIX}/lib/libfactory.a" \
    "${PREFIX}/lib/libpolys.a" \
    "${PREFIX}/lib/libomalloc.a" \
    "${PREFIX}/lib/libsingular_resources.a" \
    -Wl,--no-whole-archive \
    -L"${PREFIX}/lib" \
    -lgmp -lflint -lntl -lmpfr -lcddgmp -lnormaliz -lmathicgb -lmathic -lmemtailor \
    -lm \
    -Wl,-rpath,/lib \
    -o "${PREFIX}/lib/libSingular.so"
