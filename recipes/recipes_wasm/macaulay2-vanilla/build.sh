#!/usr/bin/env bash
set -euxo pipefail 

cd M2/BUILD/build

# Match Macaulay2's LAPACK declarations to the Fortran OpenBLAS ABI used by wasm.
LAPACK_HPP=../../Macaulay2/e/basic-mutable-matrices/lapack.hpp

if ! grep -q 'M2_WASM_OPENBLAS_ABI_PATCH' "$LAPACK_HPP"; then
    grep -qE '^[[:space:]]*#include[[:space:]]*<stddef.h>[[:space:]]*$' \
      "$LAPACK_HPP" \
    || sed -i '/^extern "C" {/i\
#include <stddef.h>' "$LAPACK_HPP"

    sed -z -E -i \
      -e 's/(^|\n)([[:space:]]*)int[[:space:]]+(dgesv_|dgeev_|dsyev_|dgesvd_|dgesdd_|dgels_|dgelss_|dgeqrf_|dorgqr_|zgesv_|zgeev_|zheev_|zgetrf_|zgesvd_|zgesdd_|zgels_|zgelss_|zgeqrf_|zungqr_)[[:space:]]*\(/\1\2void \3(/g' \
      -e 's/(void[[:space:]]+(dgeev_|dsyev_|dgesvd_|zgeev_|zheev_|zgesvd_)[[:space:]]*\([^;]*)(\);)/\1, size_t = 1, size_t = 1\3/g' \
      -e 's/(void[[:space:]]+(dgesdd_|dgels_|zgesdd_|zgels_)[[:space:]]*\([^;]*)(\);)/\1, size_t = 1\3/g' \
      "$LAPACK_HPP"

    sed -i '/^extern "C" {/i\
/* M2_WASM_OPENBLAS_ABI_PATCH */' "$LAPACK_HPP"
fi

# Match scclib.c to the generated Expr-returning profiler_stacktrace function.
SCCLIB_C=../../Macaulay2/d/scclib.c
sed -i \
  's/^extern void profiler_stacktrace(int);$/extern void *profiler_stacktrace(int);/' \
  "$SCCLIB_C"
grep -q '^extern void \*profiler_stacktrace(int);$' "$SCCLIB_C"


# Patch CMake dependency checks for Emscripten, use packaged static libraries， remove readline and quadmath.
# fflas-ffpack's headers call openblas_set_num_threads() unless this macro is
# defined; M2 links the Netlib CBLAS/BLAS archives, which have no OpenBLAS API.
sed -i '/^add_subdirectory(c) /i add_compile_definitions(__FFLASFFPACK_OPENBLAS_NT_ALREADY_SET)' \
  ../../Macaulay2/CMakeLists.txt
grep -q '^add_compile_definitions(__FFLASFFPACK_OPENBLAS_NT_ALREADY_SET)$' \
  ../../Macaulay2/CMakeLists.txt

# Boost 1.92 in emscripten-forge has no stacktrace library, so header-only
# stacktrace would use _Unwind_Backtrace, unavailable in the wasm runtime.
# This fork picks the Boost.Stacktrace backend in CMake; select the no-op one.
sed -i '/^set(CMAKE_REQUIRED_INCLUDES "${Boost_INCLUDE_DIRS}")$/i\
set(Boost_stacktrace_definitions BOOST_STACKTRACE_USE_NOOP)' \
  ../../cmake/check-libraries.cmake
grep -q '^set(Boost_stacktrace_definitions BOOST_STACKTRACE_USE_NOOP)$' \
  ../../cmake/check-libraries.cmake

sed -i '/CMP0167/d' \
  ../../cmake/check-libraries.cmake

sed -i '/add_subdirectory(memtailor)/d' \
  ../../Macaulay2/e/CMakeLists.txt

sed -i '/add_subdirectory(mathic)/d' \
  ../../Macaulay2/e/CMakeLists.txt

sed -i '/add_subdirectory(mathicgb)/d' \
  ../../Macaulay2/e/CMakeLists.txt

sed -i '/target_compile_options(mathicgb/,/)/d' \
  ../../Macaulay2/e/CMakeLists.txt

sed -i '/export(TARGETS.*mathicgb/,/)/d' \
  ../../Macaulay2/CMakeLists.txt

sed -i \
  "s|PUBLIC memtailor mathic mathicgb|PUBLIC $PREFIX/lib/libmemtailor.a $PREFIX/lib/libmathic.a $PREFIX/lib/libmathicgb.a|g" \
  ../../Macaulay2/e/CMakeLists.txt

sed -i \
  's|mathicgb mathic memtailor||g' \
  ../../Macaulay2/e/CMakeLists.txt

# pzinn's fork links CoCoALib by bare name (-lcocoa); point it at the packaged static library.
sed -i \
  "s|PUBLIC cocoa)|PUBLIC $PREFIX/lib/libcocoa.a)|" \
  ../../Macaulay2/e/CMakeLists.txt

# libxml2-static contains unresolved zlib symbols; link the static zlib last so
# it appears after libxml2 in the M2-engine interface.
echo "target_link_libraries(M2-engine PUBLIC \"$PREFIX/lib/libz.a\")" \
  >> ../../Macaulay2/e/CMakeLists.txt
grep -q 'lib/libz.a' ../../Macaulay2/e/CMakeLists.txt

sed -i '/quadmath/d' \
  ../../Macaulay2/d/CMakeLists.txt

cat << 'EOF' >> ../../Macaulay2/d/CMakeLists.txt

if(EMSCRIPTEN)
  add_custom_target(M2-generated-sources
    DEPENDS ${_c_source}
  )
endif()
EOF

sed -i '/find_package(Readline/d' \
  ../../cmake/check-libraries.cmake

sed -i '/find_package(History/d' \
  ../../cmake/check-libraries.cmake

sed -i 's/READLINE HISTORY //g' \
  ../../cmake/check-libraries.cmake

sed -i '/readline\/readline.h/d' \
  ../../Macaulay2/d/M2lib.c

sed -i '/readline\/history.h/d' \
  ../../Macaulay2/d/M2lib.c

sed -i '/Functions dealing with libreadline/,$d' \
  ../../Macaulay2/d/M2lib.c

cat << 'EOF' >> ../../Macaulay2/d/M2lib.c

#include <stdio.h>
#include <string.h>

int system_readHistory(char *filename)
{
    return 0;
}

int system_appendHistory(int n, char *filename)
{
    return 0;
}

void system_addHistory(char *buf)
{
}

char *system_getHistory(const int n)
{
    return NULL;
}

int system_historyLength()
{
    return 0;
}

void system_initReadlineVariables(void)
{
}

int system_readline(
    M2_string buffer,
    int len,
    int offset,
    M2_string prompt)
{
    char *p = M2_tocharstar(prompt);

    printf("%s", p);
    fflush(stdout);

    freemem(p);

    char *buf_ptr = (char *)buffer->array + offset;

    if (fgets(buf_ptr, len, stdin) == NULL)
        return 0;

    return (int)strlen(buf_ptr);
}
EOF

sed -i '/readline\/readline.h/d' \
  ../../Macaulay2/d/version.dd

sed -i \
  's/"readline version" => Ccode(constcharstar,"stringize(RL_VERSION_MAJOR) \\".\\" stringize(RL_VERSION_MINOR)"),/"readline version" => "not present",/g' \
  ../../Macaulay2/d/version.dd

sed -i '/set(NAUTY_INCLUDE_DIR NOTFOUND)/d' \
  ../../cmake/FindNauty.cmake

sed -i '/set(NAUTY_LIBRARIES NOTFOUND)/d' \
  ../../cmake/FindNauty.cmake

sed -i '/_NAUTY_check_version()/d' \
  ../../cmake/FindNauty.cmake

echo \
  "list(APPEND NORMALIZ_LIBRARIES \"$PREFIX/lib/libcocoa.a\" \"$PREFIX/lib/libeanticxx.a\" \"$PREFIX/lib/libeantic.a\")" \
  >> ../../cmake/FindNormaliz.cmake

echo \
  "list(APPEND FACTORY_LIBRARIES \"$PREFIX/lib/libomalloc.a\" \"$PREFIX/lib/libsingular_resources.a\")" \
  >> ../../cmake/FindFactory.cmake

# Remove GC for scc1, use NODERAWFS so that it can access local filesystem to compile D code in nodejs environment.
sed -i \
  '/#include "M2\/config.h"/a #include <stdlib.h>' \
  ../../Macaulay2/c/scc.h

sed -i \
  's/GC_MALLOC(n)/calloc(1, n)/g' \
  ../../Macaulay2/c/scc1.c

sed -i \
  's/\/\* GC_MALLOC clears the memory \*\//\/\* calloc clears the memory \*\//g' \
  ../../Macaulay2/c/scc1.c

sed -i \
  's/GC_INIT();/(void)0;/g' \
  ../../Macaulay2/c/scc1.c

sed -i \
  's/GC_MALLOC(bufsize \*= 2)/getmem(bufsize *= 2)/g' \
  ../../Macaulay2/c/readfile.c

sed -i \
  's/GC_FREE(w);/free(w);/g' \
  ../../Macaulay2/c/chk.c

sed -i '/^if(BDWGC_FOUND AND GDBM_FOUND)$/,/^endif()$/c\
if(GDBM_FOUND)\
  target_link_libraries(scc1\
    ${GDBM_LIBRARY} ${CMAKE_DL_LIBS})\
  target_include_directories(scc1 PUBLIC\
    $<BUILD_INTERFACE:${GDBM_INCLUDE_DIR}>)\
endif()' \
  ../../Macaulay2/c/CMakeLists.txt

cat << 'EOF' >> ../../Macaulay2/c/CMakeLists.txt

if(EMSCRIPTEN)
  target_link_options(scc1 PRIVATE
    "-sFORCE_FILESYSTEM=1"
    "-sNODERAWFS=1"
  )
endif()
EOF

# The help databases are made below by M2 running under Node, where system()
# works but pipes ("!command") do not: emscripten has no fork(). Run the two
# commands that are piped while documentation and packages load through
# system() and a temporary file instead: "M2 --help" in the documentation of
# Macaulay2Doc, and the version check of findProgram (normaliz, msolve).
sed -i \
  's@M2Usage := get("!" | commandLine#0 | " --help");@M2Usage := (f := temporaryFileName(); run(format(prefixDirectory | currentLayout#"bin" | "M2-binary") | " --help > " | format f); get f);@' \
  ../../Macaulay2/packages/Macaulay2Doc/ov_getting_started.m2

sed -i \
  's@get("!" | pathToTry |$@(cmd -> (run(cmd | " > " | (out := temporaryFileName())); get out))(pathToTry |@' \
  ../../Macaulay2/m2/programs.m2

# Adapt the interpreter to single-threaded wasm and replace constructor behavior with explicit initialization.
sed -i \
  '/if (flags & constructor_F) put(" __attribute__ ((constructor))");/d' \
  ../../Macaulay2/c/cprint.c

sed -i '/#define GC_THREADS 1/d' \
  ../../include/M2/gc-include.h

sed -i '/#define GC_LINUX_THREADS/d' \
  ../../include/M2/gc-include.h

sed -i \
  's/if (gotArg("--no-threads", argv)) {/if (true) {/' \
  ../../Macaulay2/bin/main.cpp

sed -E -i \
  's/pthread_kill\(interpThread,[[:space:]]*SIGINT\);/(void)0;/g' \
  ../../Macaulay2/system/supervisor.cpp

sed -E -i \
  's/pthread_kill\(interpThread,[[:space:]]*SIGALRM\);/(void)0;/g' \
  ../../Macaulay2/system/supervisor.cpp

sed -E -i \
  's/pthread_kill\(interpThread,[[:space:]]*SIGUSR1\);/(void)0;/g' \
  ../../Macaulay2/system/supervisor.cpp

sed -i \
  's/const static unsigned int numCores = std::thread::hardware_concurrency();/const static unsigned int numCores = 1;/' \
  ../../Macaulay2/system/supervisor.cpp

sed -i '/^  void\*\* TS_Get_LocalArray()/,/^  int getAllowableThreads()/c\
  static void* wasmThreadLocalMemory[1024] = {0};\
  static int wasmThreadLocalIdCounter = 1;\
\
  void** TS_Get_LocalArray()\
  {\
    return wasmThreadLocalMemory;\
  }\
\
  void** TS_Get_Local(int refno)\
  {\
    if (refno <= 0 || refno >= 1024)\
      abort();\
\
    return &wasmThreadLocalMemory[refno];\
  }\
\
  void TS_Add_ThreadLocal(int* refno, const char* name)\
  {\
    (void) name;\
\
    if (*refno != 0)\
      return;\
\
    if (wasmThreadLocalIdCounter >= 1024)\
      abort();\
\
    *refno = wasmThreadLocalIdCounter++;\
  }\
\
  int getAllowableThreads()' \
  ../../Macaulay2/system/supervisor.cpp

# fflas-ffpack.pc records -lopenblas from its build environment; use the
# static Netlib BLAS/CBLAS instead so M2-binary stays a self-contained wasm
# module.
sed -i 's/-lopenblas/-lcblas -lblas/' "$PREFIX/lib/pkgconfig/fflas-ffpack.pc"
grep -Fq -- '-lcblas -lblas' "$PREFIX/lib/pkgconfig/fflas-ffpack.pc"

# Bypass cmake checking system again.
sed -i '/find_program(LDD ldd)/,/^endif()$/c\
set(LDD "")' \
  ../../Macaulay2/bin/CMakeLists.txt

# Build M2 with NODERAWFS first, then rebuild with browser runtime.
cat << 'EOF' >> ../../Macaulay2/bin/CMakeLists.txt

option(
  M2_EMSCRIPTEN_RUNTIME_BUNDLE
  "Build the final M2 runtime for a file_packager MEMFS data bundle"
  OFF
)

if(EMSCRIPTEN)
  target_link_options(M2-binary PRIVATE

    "-sTOTAL_STACK=32mb"
    "-sINITIAL_MEMORY=2gb"
    "-sALLOW_MEMORY_GROWTH=1"
    "-sMAXIMUM_MEMORY=4gb"
    "-sFORCE_FILESYSTEM=1"
    "-sEXIT_RUNTIME=1"
  )

  if(M2_EMSCRIPTEN_RUNTIME_BUNDLE)
    target_link_options(M2-binary PRIVATE
      "-sNODERAWFS=0"
      "-sENVIRONMENT=web,worker"
      "-lidbfs.js"
      "-sEXPORTED_RUNTIME_METHODS=FS,IDBFS,ENV,PATH,callMain"
    )
  else()
    target_link_options(M2-binary PRIVATE
      "-sNODERAWFS=1"
    )
  endif()
endif()
EOF

sed -i '/file(MAKE_DIRECTORY ${M2_DIST_PREFIX}\/${M2_INSTALL_BINDIR})/i\
if(EMSCRIPTEN)\
  string(CONFIGURE "#!/bin/sh\\n${EXPORT_STRING} exec node --max-old-space-size=4096 `dirname \\"$0\\"`/M2@EXE@ \\"$@\\"" M2_CONTENT @ONLY)\
endif()' \
  ../../Macaulay2/bin/CMakeLists.txt

# Fake executable to bypass cmake library checking.
FAKE_BIN="$PWD/fake-bin"

mkdir -p "$FAKE_BIN"

cat > "$FAKE_BIN/normaliz" << 'EOF'
#!/bin/sh
exit 0
EOF

chmod +x "$FAKE_BIN/normaliz"

cat > "$FAKE_BIN/dreadnaut" << 'EOF'
#!/bin/sh
exit 0
EOF

chmod +x "$FAKE_BIN/dreadnaut"

# wasm64 pointers double the in-memory size of M2's data structures, and
# with the GC disabled below, help database creation for Macaulay2Doc and
# LocalRings peaks at ~4.8 GB RSS on wasm64 (2.9 GB on wasm32). Raise the
# wasm64 heap limit above the 4 GB in the patch.
M2_MAXIMUM_MEMORY_FLAG=4GB
if [[ "${target_platform}" == "emscripten-wasm64" ]]; then
  M2_MAXIMUM_MEMORY_FLAG=8GB
  sed -i 's/"-sMAXIMUM_MEMORY=4gb"/"-sMAXIMUM_MEMORY=8gb"/' \
    ../../Macaulay2/bin/CMakeLists.txt
  grep -q -- '-sMAXIMUM_MEMORY=8gb' ../../Macaulay2/bin/CMakeLists.txt
fi

# Factory's gftables come from singular-data in the host env; FindFactory
# only finds them when told where, and build-libraries then copies them into
# usr-dist/common/share/Macaulay2/Core/factory for M2-core.
emcmake cmake \
      ${CMAKE_ARGS} \
      -S ../.. \
      -B . \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_PREFIX_PATH="$PREFIX" \
      -DCMAKE_FIND_ROOT_PATH="$PREFIX" \
      -DGFTABLESDIR="$PREFIX/share/factory" \
      -DBLA_VENDOR=Generic \
      -DBLAS_LIBRARIES="$PREFIX/lib/libcblas.a;$PREFIX/lib/libblas.a" \
      -DLAPACK_LIBRARIES="$PREFIX/lib/liblapack.a;$PREFIX/lib/libcblas.a;$PREFIX/lib/libblas.a;$PREFIX/lib/libflang_rt.runtime.a" \
      -DBoost_NO_BOOST_CMAKE=ON \
      -DWITH_OMP=OFF \
      -DCMAKE_DISABLE_FIND_PACKAGE_OpenMP=ON \
      -DCMAKE_EXE_LINKER_FLAGS="-s ALLOW_MEMORY_GROWTH=1 -s TOTAL_STACK=32MB -s INITIAL_MEMORY=2GB -s MAXIMUM_MEMORY=$M2_MAXIMUM_MEMORY_FLAG -s FORCE_FILESYSTEM=1" \
      -DM2_EMSCRIPTEN_RUNTIME_BUNDLE=OFF \
      -DWITH_PYTHON=OFF \
      -DCMAKE_DISABLE_FIND_PACKAGE_LATEX=ON \
      -DCHECK_LIBRARY_COMPATIBILITY=OFF \
      -DNAUTY_EXECUTABLE="$FAKE_BIN/dreadnaut" \
      -DNAUTY_INCLUDE_DIR="$PREFIX/include" \
      -DNAUTY_LIBRARIES="$PREFIX/lib/libnauty.a" \
      -DNAUTY_VERSION_OK=ON \
      -DNORMALIZ_EXECUTABLE="$FAKE_BIN/normaliz" \
      -DNORMALIZ_INCLUDE_DIR="$PREFIX/include" \
      -DNORMALIZ_LIBRARIES="$PREFIX/lib/libnormaliz.a" \
      -DBUILD_NATIVE=OFF

emmake make build-libraries

emmake make M2-generated-sources

# Reproduce DLIST order.
M2_D_ORDER=(
  arithmetic
  atomic
  M2
  system
  strings
  varstrin
  strings1
  vararray
  ctype
  nets
  varnets
  interrupts
  pthread0
  stdiop0
  gmp
  ballarith
  engine
  xml
  stdio0
  errio
  parse
  expr
  basic
  stdio
  util
  stdiop
  err
  gmp1
  tokens
  getline
  lex
  parser
  binding
  common
  convertr
  struct
  classes
  buckets
  equality
  hashtables
  regex
  debugging
  evaluate
  sets
  mysql
  mysqldummy
  pthread
  actors
  actors2
  actors3
  actors4
  xmlactors
  actors5
  chrono
  profiler
  threads
  python
  interface
  interface2
  monoid
  monomial_ordering
  texmacs
  boostmath
  atomic2
  json
  ffi
  interp
  version
)

# The following script finds each generated Macaulay2 module’s __prepare() function,
# collects those function names, generates declarations and calls for them, then creates a modified main.cpp that:
# - It disables the GC after GC_INIT().
# - It initializes static thread-local data.
# - It explicitly calls every discovered __prepare() function in module order.
PREPARE_FUNCTIONS=()

for module in "${M2_D_ORDER[@]}"; do

    if [[ -f "Macaulay2/d/${module}-tmp.c" ]]; then

        src="Macaulay2/d/${module}-tmp.c"

    elif [[ -f "Macaulay2/d/${module}-tmp.cc" ]]; then

        src="Macaulay2/d/${module}-tmp.cc"

    else

        continue

    fi

    prepare="$(
        grep -E \
          '^void[[:space:]]+[A-Za-z_][A-Za-z0-9_]*__prepare[[:space:]]*\(\)[[:space:]]*\{' \
          "$src" \
        | head -n 1 \
        | sed -E \
          's/^void[[:space:]]+([A-Za-z_][A-Za-z0-9_]*__prepare)[[:space:]]*\(\)[[:space:]]*\{.*/\1/' \
        || true
    )"

    if [[ -z "$prepare" ]]; then

        echo "ERROR: no _prepare routine found in $src" >&2
        exit 1

    fi

    PREPARE_FUNCTIONS+=("$prepare")

done

PREPARE_DECLS="$PWD/M2-prepare-declarations.inc"
PREPARE_CALLS="$PWD/M2-prepare-calls.inc"

: > "$PREPARE_DECLS"
: > "$PREPARE_CALLS"

for prepare in "${PREPARE_FUNCTIONS[@]}"; do

    printf 'extern "C" void %s(void);\n' \
      "$prepare" \
      >> "$PREPARE_DECLS"

    printf '  %s();\n' \
      "$prepare" \
      >> "$PREPARE_CALLS"

done

MAIN_CPP="../../Macaulay2/bin/main.cpp"
MAIN_NEW="$PWD/main.cpp.explicit-prepares"

awk \
  -v declarations="$PREPARE_DECLS" \
  -v calls="$PREPARE_CALLS" \
  '
  function emit_file(path,    line) {
      while ((getline line < path) > 0)
          print line
      close(path)
  }

  {
      print

      if ($0 ~ /^extern "C" void system_cpuTime_init\(\);$/) {
          print ""
          print "void staticThreadLocalInit(void);"
          print ""
          emit_file(declarations)
          print ""
      }

      if ($0 ~ /^[[:space:]]*GC_INIT\(\);[[:space:]]*$/) {
          print ""
          print "  GC_disable();"
          print ""
          print "  staticThreadLocalInit();"
          print ""
          emit_file(calls)
          print ""
      }
  }
  ' \
  "$MAIN_CPP" \
  > "$MAIN_NEW"

mv "$MAIN_NEW" "$MAIN_CPP"

emmake make M2-binary

M2_BINARY_JS="$(
  find "$PWD/usr-dist" \
    -type f \
    -path '*/bin/M2-binary.js' \
    -print \
    -quit
)"

if [[ -z "$M2_BINARY_JS" ]]; then
    echo "ERROR: M2-binary.js not found under $PWD/usr-dist" >&2
    exit 1
fi

M2_BINARY_DIR="$(dirname "$M2_BINARY_JS")"

# patch tty handling
sed -i \
  's/tty:true,seekable:false/tty:false,seekable:false/g' \
  "$M2_BINARY_JS"

emmake make M2-core

# Help databases. Without them, help loads the documentation from the package
# sources at run time, which fails in the browser. For each package, write
# the raw documentation database that installPackage would write (the
# examples run when help shows them, and no HTML is made), in the layout of
# /m2: lib/Macaulay2/PKG/cache/rawdocumentation-dcba-4.db, plus the directory
# share/doc/Macaulay2/PKG/, without which help ignores the database. gdbm
# files depend on the architecture, so this wasm32 M2 makes them, under Node.
cat > "$M2_BINARY_DIR/M2-binary" << 'EOF'
#!/bin/sh
exec node --max-old-space-size=4096 "$(dirname "$0")/M2-binary.js" "$@"
EOF
# Packages that look for these programs as they load: stand-ins, as nothing runs them here.
cat > "$M2_BINARY_DIR/normaliz" << 'EOF'
#!/bin/sh
case "$1" in --version) echo "Normaliz 3.11.1";; esac
EOF
cat > "$M2_BINARY_DIR/msolve" << 'EOF'
#!/bin/sh
case "$1" in -V) echo "0.9.0";; esac
EOF
chmod +x "$M2_BINARY_DIR/M2-binary" "$M2_BINARY_DIR/normaliz" "$M2_BINARY_DIR/msolve"

cat > "$PWD/help-database.m2" << 'EOF'
debug Core
pkg := loadPackage(PKG, LoadDocumentation => true, DebuggingMode => true, Reload => true);
use pkg;
currentPackage = pkg;
rawDoc := pkg#"raw documentation";
-- the nodes of installPackage
fkeys := unique apply(nonnull join(
    apply(pairs pkg.Dictionary, (name, sym) ->
	if not match("\\$", name) then makeDocumentTag(sym, Package => pkg)),
    apply(values rawDoc, rawdoc -> rawdoc.DocumentTag),
    {makeDocumentTag(pkg#"pkgname", Package => pkg)}), format);
makeDirectory databaseDirectory(Layout#1, PREFIX, PKG);
docdir := PREFIX | replace("PKG", PKG, Layout#1#"packagedoc");
makeDirectory docdir;
docdir | ".keep" << close;
db := openDatabaseOut databaseFilename(Layout#1, PREFIX, PKG);
scan(fkeys, fkey -> if rawDoc#?fkey then
    db#fkey = evaluateWithPackage(getpkg "Text", rawDoc#fkey, toExternalString));
close db;
EOF

# These need dynamic linking (libffi), which this build does not have, to load.
NO_HELP_DATABASE=" ForeignFunctions RInterface Padic "
FAILED=""
while IFS= read -r package; do
    if ! "$M2_BINARY_DIR/M2" --webapp -q --stop --silent --no-preload --no-threads \
         -e "PKG = \"$package\"; PREFIX = \"$PWD/usr-dist/common/\"" \
         "$PWD/help-database.m2" -e "exit 0" > "help-database-$package.log" 2>&1; then
        echo "no help database for $package:"
        tail -n 20 "help-database-$package.log"
        [[ "$NO_HELP_DATABASE" == *" $package "* ]] || FAILED="$FAILED $package"
    fi
done < <(grep -v '^#' ../../Macaulay2/packages/=distributed-packages | grep -v '^[[:space:]]*$')
rm -f "$M2_BINARY_DIR/normaliz" "$M2_BINARY_DIR/msolve"
if [[ -n "$FAILED" ]]; then
    echo "ERROR: failed to write the help databases of:$FAILED" >&2
    exit 1
fi

# Bundle all packages into M2.data.
mkdir -p "$PWD/usr-dist/common/share/Macaulay2"

while IFS= read -r package_file; do
    package_name="$(basename "$package_file" .m2)"
    cp "$package_file" "$PWD/usr-dist/common/share/Macaulay2/$package_name.m2"
    if [[ -d "../../Macaulay2/packages/$package_name" ]]; then
        mkdir -p "$PWD/usr-dist/common/share/Macaulay2/$package_name"
        cp -a "../../Macaulay2/packages/$package_name/." "$PWD/usr-dist/common/share/Macaulay2/$package_name/"
    fi
done < <(
    find ../../Macaulay2/packages -maxdepth 1 -type f -name '*.m2' -print | LC_ALL=C sort
)

for metadata_file in '=distributed-packages' '=supplanted-packages' CertificationTemplate; do
    if [[ -f "../../Macaulay2/packages/$metadata_file" ]]; then
        cp "../../Macaulay2/packages/$metadata_file" "$PWD/usr-dist/common/share/Macaulay2/$metadata_file"
    fi
done

if [[ -d ../../Macaulay2/packages/supplanted-packages ]]; then
    mkdir -p "$PWD/usr-dist/common/share/Macaulay2/supplanted-packages"
    cp -a ../../Macaulay2/packages/supplanted-packages/. "$PWD/usr-dist/common/share/Macaulay2/supplanted-packages/"
fi

mkdir -p "$PWD/usr-dist/common/bin"
touch "$PWD/usr-dist/common/bin/M2"

mkdir -p "${PREFIX}/bin/macaulay2-vanilla"

EMSCRIPTEN_DIR="$(dirname "$(readlink -f "$(command -v emcc)")")"
python3 "${EMSCRIPTEN_DIR}/tools/file_packager.py" \
  "${PREFIX}/bin/M2.data" \
  --preload "${PWD}/usr-dist/common@/m2" \
  --js-output="${PREFIX}/bin/M2.data.js"

# Reconfigure the same CMake cache and rebuild M2-binary.
emcmake cmake \
  ${CMAKE_ARGS} \
  -S ../.. \
  -B . \
  -DM2_EMSCRIPTEN_RUNTIME_BUNDLE=ON

rm -f \
  "$M2_BINARY_DIR/M2-binary.js" \
  "$M2_BINARY_DIR/M2-binary.wasm"

emmake make M2-binary

cp "$M2_BINARY_DIR/M2-binary.js" \
  "${PREFIX}/bin/M2-binary.js"

cp "$M2_BINARY_DIR/M2-binary.wasm" \
  "${PREFIX}/bin/M2-binary.wasm"

cp -a "$SRC_DIR"/web/* "$PREFIX/bin/macaulay2-vanilla/"
cp "${PREFIX}/bin/M2-binary.js" "${PREFIX}/bin/macaulay2-vanilla/M2-binary.js"
cp "${PREFIX}/bin/M2-binary.wasm" "${PREFIX}/bin/macaulay2-vanilla/M2-binary.wasm"
cp "${PREFIX}/bin/M2.data" "${PREFIX}/bin/macaulay2-vanilla/M2.data"
cp "${PREFIX}/bin/M2.data.js" "${PREFIX}/bin/macaulay2-vanilla/M2.data.js"
