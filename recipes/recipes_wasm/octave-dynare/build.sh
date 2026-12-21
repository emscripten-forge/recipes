#!/bin/bash
set -euxo pipefail

DYNARE_ROOT="$PREFIX/lib/dynare"
ARCH="${target_platform#emscripten-}"
EMBUILDER_FLAGS=(--pic)
if [[ "$ARCH" == wasm64 ]]; then
    EMBUILDER_FLAGS+=(--wasm64)
fi

pushd preprocessor/src

sed -i.bak \
    -e 's/^main(int argc, char\*\* argv)$/dynare_preprocessor_main(int argc, char** argv)/' \
    -e '/dup2(STDOUT_FILENO, STDERR_FILENO);/d' \
    DynareMain.cc
grep -q '^dynare_preprocessor_main(int argc' DynareMain.cc
! grep -q 'dup2(' DynareMain.cc

flex -Ca -o DynareFlex.cc DynareFlex.ll
flex -Ca -o macro/Tokenizer.cc macro/Tokenizer.ll
bison -W -o DynareBison.cc DynareBison.yy
bison -W -o macro/Parser.cc macro/Parser.yy
cp "$BUILD_PREFIX/include/FlexLexer.h" .

echo "#define PACKAGE_VERSION \"${PKG_VERSION}\"" > package_version.h
printf '%s\n' *.cc macro/*.cc | xargs -P "${CPU_COUNT}" -n 1 \
    em++ -std=gnu++20 -O2 -fPIC -fwasm-exceptions -include package_version.h \
    -Dexit=dynare_preprocessor_exit -I. -Imacro -I"$PREFIX/include" -c

OCTAVE_INC=$(echo "$PREFIX"/include/octave-*)
em++ -std=gnu++20 -O2 -fPIC -fwasm-exceptions -I"$OCTAVE_INC" -I"$OCTAVE_INC/octave" -I"$PREFIX/include" \
    -c "$RECIPE_DIR/dynare_preprocessor.cc" -o dynare_preprocessor_oct.o

embuilder build libc++-legacyexcept "${EMBUILDER_FLAGS[@]}"
mkdir -p cxxshim
pushd cxxshim
embuilder build libc "${EMBUILDER_FLAGS[@]}"
emar x "$(em-config CACHE)/sysroot/lib/${ARCH}-emscripten/pic/libc++-legacyexcept.a" \
    atomic.o chrono.o directory_iterator.o filesystem_error.o operations.o optional.o path.o regex.o variant.o
emar x "$(em-config CACHE)/sysroot/lib/${ARCH}-emscripten/pic/libc.a" unlinkat.o syscall_ret.o
emcc -O2 -fPIC -c "$RECIPE_DIR/octave_cli_shim.c" -o octave_cli_shim.o
popd

em++ -shared -fPIC -fwasm-exceptions -O2 *.o cxxshim/*.o -o dynare_preprocessor.oct

popd

MEX_DEFS=(-DOCTAVE_MEX_FILE '-DMEXEXT=".mex"' -DMX_HAS_INTERLEAVED_COMPLEX=1 -DOCTAVE_MEX_SOVERSION=1)
mkdir -p mex_build
pushd mex_build
for f in matlab_mex.F08 blas.F08 lapack.F08 mjdgges/mjdgges.f08; do
    $FC $FFLAGS $FPICFLAGS $FINTRINSIC_MODS -cpp -O2 "${MEX_DEFS[@]}" -c "../mex/sources/$f"
done
for f in octave_interleaved.c octave_mex_soversion.c; do
    emcc -O2 -fPIC "${MEX_DEFS[@]}" -c "../mex/sources/$f"
done
emcc -O2 -fPIC "${MEX_DEFS[@]}" -I"$OCTAVE_INC/octave" -c "$RECIPE_DIR/fortran_mex_shim.c"
OCTAVE_LIBDIR=$(echo "$PREFIX"/lib/octave/[0-9]*)
emcc -shared -fPIC -O2 *.o -L"$PREFIX/lib" -llapack -lblas -lflang_rt.runtime \
    -L"$OCTAVE_LIBDIR" -loctmex -Wl,-rpath,"\$ORIGIN/../../../octave/$(basename "$OCTAVE_LIBDIR")" -o mjdgges.mex
popd

mkdir -p "$DYNARE_ROOT/mex/octave"
cp -r matlab "$DYNARE_ROOT/"
rm "$DYNARE_ROOT/matlab/dynare_version.m.in"
sed "s/@PACKAGE_VERSION@/${PKG_VERSION}/" matlab/dynare_version.m.in > "$DYNARE_ROOT/matlab/dynare_version.m"
cp preprocessor/src/dynare_preprocessor.oct "$DYNARE_ROOT/mex/octave/"
cp mex_build/mjdgges.mex "$DYNARE_ROOT/mex/octave/"
mkdir -p "$DYNARE_ROOT/contrib/ms-sbvar/TZcode"
cp -r contrib/ms-sbvar/TZcode/MatlabFiles "$DYNARE_ROOT/contrib/ms-sbvar/TZcode/"
