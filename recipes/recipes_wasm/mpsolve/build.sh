#!/usr/bin/env bash
set -euxo pipefail

# Match Bison's parser calls to the reentrant Flex scanner ABI.
YACC_PARSER=src/libmps/monomial/yacc-parser.y

sed -i \
  -e '/^[[:space:]]*%lex-param[[:space:]]*{[[:space:]]*void[[:space:]]*\*[[:space:]]*data[[:space:]]*}[[:space:]]*$/d' \
  -e 's|^[[:space:]]*extern int yylex(void \* yylval, void \* scanner, void \* data);|  extern int yylex(YYSTYPE * yylval, void * scanner);|' \
  -e 's|^[[:space:]]*extern int yyerror(void\*,void\*,const char\*);|  extern void yyerror(void*,void*,const char*);|' \
  "$YACC_PARSER"

! grep -qE '^[[:space:]]*%lex-param[[:space:]]*{[[:space:]]*void[[:space:]]*\*[[:space:]]*data[[:space:]]*}' \
  "$YACC_PARSER"
grep -Fq 'extern int yylex(YYSTYPE * yylval, void * scanner);' \
  "$YACC_PARSER"
grep -Fq 'extern void yyerror(void*,void*,const char*);' \
  "$YACC_PARSER"

# Force regeneration from the corrected grammar instead of compiling the
# incompatible parser files shipped in the release tarball.
rm -f \
  src/libmps/monomial/yacc-parser.c \
  src/libmps/monomial/yacc-parser.h

# wasm is single-threaded and emscripten's pthread_create is a stub, so force
# the thread pool to one worker: mps_thread_pool_assign() then runs each job
# synchronously instead of queueing it for a worker thread that will never run.
sed -i \
  -e 's/cores = sysconf (_SC_NPROCESSORS_ONLN);/cores = 1;/' \
  -e 's/cores = 8;/cores = 1;/' \
  src/libmps/system/threading.c
grep -q 'cores = 1;' src/libmps/system/threading.c

export CPPFLAGS="${CPPFLAGS:-} -I${PREFIX}/include"
export LDFLAGS="${LDFLAGS:-} -L${PREFIX}/lib"
export CXXFLAGS="${CXXFLAGS:-} -std=c++11 -fPIC"
export CFLAGS="${CFLAGS:-} -Wno-implicit-function-declaration -fPIC"
export YACC="bison -y"

disable_examples=xyes emconfigure ./configure \
    --build=${BUILD} \
    --host=${HOST} \
    --disable-shared \
    --enable-static \
    --disable-examples \
    --disable-ui \
    --disable-documentation \
    --prefix="${PREFIX}"

emmake make -j${CPU_COUNT:-4}
emmake make install

# The package is the static library; the MPSolve command-line program is not
# part of it.
rm -rf "${PREFIX}/bin/mpsolve" "${PREFIX}/bin/mpsolve.wasm"
