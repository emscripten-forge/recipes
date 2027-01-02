#!/usr/bin/env bash
set -euxo pipefail

strip_arch() { echo "${1:-}" | sed -E 's/-march=[^ ]+//g; s/-mtune=[^ ]+//g'; }

export PKG_CONFIG_PATH="${PREFIX}/lib/pkgconfig"

# Run configure-time Emscripten probes under Node; these are required dependency checks, not a test suite.
export POLYMAKE_TEST_RUNNER="node"
export POLYMAKE_TEST_SUFFIX=".js"
export POLYMAKE_TEST_LDFLAGS="-sEXIT_RUNTIME=1 -sALLOW_MEMORY_GROWTH=1"

# Native Perl drives configure/xsubpp; the target WASM Perl is only compiled and linked against.
BUILD_PERL="${BUILD_PREFIX}/bin/perl"

EMSCRIPTEN_DIR="$(dirname "$(readlink -f "$(command -v emcc)")")"

TARGET_PERL_ARCHLIB="$(ls -d "${PREFIX}"/lib/perl5/*/core_perl | head -n1)"
TARGET_PERL_CORE="${TARGET_PERL_ARCHLIB}/CORE"
TARGET_PERL_PRIVLIB="${PREFIX}/lib/perl5/core_perl"
TARGET_PERL_CONFIG="${TARGET_PERL_ARCHLIB}/Config_heavy.pl"

target_perl_cfg() { sed -n "s/^$1='\(.*\)'\$/\1/p" "${TARGET_PERL_CONFIG}" | head -n1; }

TARGET_PERL_VERSION="$(target_perl_cfg version)"      
TARGET_PERL_CCFLAGS="$(target_perl_cfg ccflags)"
TARGET_PERL_VERSION_ID="${TARGET_PERL_VERSION//./}"   

# Static Perl has no DynaLoader, so link and bootstrap its XS extension archives explicitly.
POLYMAKE_PERL_STATIC_EXT="$(cd "${TARGET_PERL_ARCHLIB}/auto" && find . -name '*.a' | sed -E 's|^\./||; s|/[^/]+\.a$||' | sort -u | tr '\n' ' ')"
export POLYMAKE_PERL_STATIC_EXT

PERL_EXT_ARCHIVES=()
while IFS= read -r a; do
    PERL_EXT_ARCHIVES+=("$a")
done < <(find "${TARGET_PERL_ARCHLIB}/auto" -name '*.a' | sort)

if [[ "${target_platform}" == "emscripten-wasm32" ]]; then
    target_arch=wasm32
    EM_TARGET_FLAGS=""
elif [[ "${target_platform}" == "emscripten-wasm64" ]]; then
    target_arch=wasm64
    EM_TARGET_FLAGS="-m64"
else
    echo "Unsupported target_platform: ${target_platform}" >&2
    exit 1
fi

EM_ARCH_FLAGS="${EM_TARGET_FLAGS} -fwasm-exceptions -sSUPPORT_LONGJMP=wasm"

# polymake 4.15 specializes std::is_default_constructible, which libc++ 22 in
# Emscripten 6 rejects with an error by default (as clang 21 does; passagemath
# issue #2337); keep it a warning.
POLYMAKE_CXXFLAGS="$(strip_arch "${CXXFLAGS:-}") ${EM_ARCH_FLAGS} -Wno-error=invalid-specialization -I${PREFIX}/include -I${PREFIX}/include/flint -I${PREFIX}/include/cddlib -I${PREFIX}/include/singular"
POLYMAKE_CFLAGS="$(strip_arch "${CFLAGS:-}") ${EM_ARCH_FLAGS} -I${PREFIX}/include"
POLYMAKE_LDFLAGS="-L${PREFIX}/lib ${EM_ARCH_FLAGS}"

# Static dependencies must be named explicitly; the stub also supplies Singular APIs unavailable in WASM.
# libscip.a carries SCIP's SoPlex interface, so it needs soplex and zlib even though
# the scip probe only asks for "-lscip -lz"; both go after -lscip in the link order.
POLYMAKE_EXTRA_LIBS="${SRC_DIR}/polymake_wasm_stubs.o -lntl -lcddgmp -lmathicgb -lmathic -lmemtailor -lsoplex-pic -lz -lgmpxx -lmpfr -lgmp"

EM_LINK_FLAGS=(
  -O2
  ${EM_ARCH_FLAGS}
  -sALLOW_MEMORY_GROWTH=1
  -sINITIAL_MEMORY=512MB
  -sMAXIMUM_MEMORY=4GB
  -sSTACK_SIZE=32MB
  -sFORCE_FILESYSTEM=1
  -sEXIT_RUNTIME=0
  -sEXPORTED_RUNTIME_METHODS=callMain,ccall,cwrap,FS,ENV
  -Wl,--allow-multiple-definition
)

emcc -c "${RECIPE_DIR}/polymake_wasm_stubs.c" -o "${SRC_DIR}/polymake_wasm_stubs.o" \
    ${EM_TARGET_FLAGS} -DPOLYMAKE_WASM_SINGULAR_DIR='"/polymake/singular"'

./configure \
    PERL="${BUILD_PERL}" \
    CC="emcc" \
    CXX="em++" \
    Arch="${target_arch}" \
    CFLAGS="${POLYMAKE_CFLAGS}" \
    CXXFLAGS="${POLYMAKE_CXXFLAGS}" \
    LDFLAGS="${POLYMAKE_LDFLAGS}" \
    LIBS="${POLYMAKE_EXTRA_LIBS}" \
    --prefix="${PREFIX}" \
    --without-prereq \
    --without-native \
    --without-openmp \
    --with-gmp="${PREFIX}" \
    --with-mpfr="${PREFIX}" \
    --with-boost="${PREFIX}" \
    --with-permlib=bundled \
    --with-bliss="${PREFIX}" \
    --with-cdd="${PREFIX}" \
    --with-flint="${PREFIX}" \
    --with-lrs="${PREFIX}" \
    --with-libnormaliz="${PREFIX}" \
    --without-nauty \
    --with-ppl="${PREFIX}" \
    --with-singular="${PREFIX}" \
    --without-java \
    --without-javaview \
    --without-polydb \
    --with-scip="${PREFIX}" \
    --with-soplex="${PREFIX}" \
    --with-sympol=bundled

# configure used the native Perl toolchain; retarget generated build settings to WASM.
sed -i "s|^AR *=.*|AR = emar|" build/config.ninja

ExtUtils_xsubpp="$("${BUILD_PERL}" -e 'for (@INC) { my $p = "$_/ExtUtils/xsubpp"; if (-f $p) { print $p; last } }')"
if [ ! -f "${ExtUtils_xsubpp}" ]; then
    ExtUtils_xsubpp="$(find "${BUILD_PREFIX}/lib" -type f -name xsubpp 2>/dev/null | head -n1)"
fi

PERLX_CONFIG="$(ls build/perlx/*/*/config.ninja | head -n1)"

cat > "${PERLX_CONFIG}" <<EOF
PERL=${BUILD_PERL}
CXXglueFLAGS=-I${TARGET_PERL_CORE} ${TARGET_PERL_CCFLAGS} -DPerlVersion=${TARGET_PERL_VERSION_ID} -Wno-nonnull -Wno-xor-used-as-pow
LIBperlFLAGS=-L${TARGET_PERL_CORE} -lperl
ExtUtils_xsubpp=${ExtUtils_xsubpp}
ExtUtils_typemap=${TARGET_PERL_PRIVLIB}/ExtUtils/typemap
EOF

ninja_var() { sed -n "s|^ *$1 *= *||p" build/config.ninja | head -n1; }

INSTALL_TOP="$(ninja_var InstallTop)"
INSTALL_ARCH="$(ninja_var InstallArch)"

# A configure rerun would overwrite the target-Perl settings above.
export POLYMAKE_NO_RECONFIGURE=1

export NM="$(em-config LLVM_ROOT)/llvm-nm"

ninja -C build/Opt -j"${CPU_COUNT:-2}" all.corelib
ninja -C build/Opt install

TOP_LIBS="$(ninja_var LIBS)"
BUNDLED_LIBS="$(sed -n 's|^bundled\.[a-z0-9_]*\.LIBS *= *||p' build/config.ninja | tr '\n' ' ')"
BUNDLED_LDFLAGS="$(sed -n 's|^bundled\.[a-z0-9_]*\.LDFLAGS *= *||p' build/config.ninja | tr '\n' ' ')"

TOP_LIBS="$(echo "${TOP_LIBS}" | sed -E 's/(^| )-l(dl|pthread)( |$)/ /g')"

# Collect real application archives for the final fused executable.
APP_ARCHIVES=()
for a in "${INSTALL_ARCH}"/lib/*; do
    case "$(basename "$a")" in
        libpolymake-apps*) continue ;;
    esac
    [ -s "$a" ] || continue
    APP_ARCHIVES+=("$a")
done

LINK_STAGE="${SRC_DIR}/link-stage"
mkdir -p "${LINK_STAGE}"
for i in "${!APP_ARCHIVES[@]}"; do
    mv "${APP_ARCHIVES[$i]}" "${LINK_STAGE}/"
    APP_ARCHIVES[$i]="${LINK_STAGE}/$(basename "${APP_ARCHIVES[$i]}")"
done

# The patched sharedmod rule archives what upstream linked, so an input that is itself
# a static library becomes an archive member rather than being unpacked: bundled sympol
# builds libsympol.a, which lands inside polytope.so and makes wasm-ld reject the whole
# archive ("file was not recognized as a valid object file").  Lift those out and link
# them separately.
LLVM_AR="$(em-config LLVM_ROOT)/llvm-ar"
NESTED_ARCHIVES=()
for a in "${APP_ARCHIVES[@]}"; do
    while IFS= read -r m; do
        [ -n "$m" ] || continue
        ( cd "${LINK_STAGE}" && "${LLVM_AR}" x "$a" "$m" )
        "${LLVM_AR}" d "$a" "$m"
        NESTED_ARCHIVES+=("${LINK_STAGE}/${m}")
    done < <("${LLVM_AR}" t "$a" | grep '\.a$' || true)
done

CALLABLE_ARCHIVE=""
for c in "${PREFIX}"/lib/libpolymake.*; do
    [ -f "$c" ] && [ ! -L "$c" ] || continue
    case "$c" in *-apps*) continue ;; esac
    CALLABLE_ARCHIVE="$c"
    break
done

rm -f "${INSTALL_ARCH}/shared"

rm -f "${INSTALL_ARCH}"/lib/*
rm -rf "${INSTALL_ARCH}/perlx"

mkdir -p "${PREFIX}/bin/polymake-wasm"

# Rebase paths in packed text files from the build prefix to the mount points
# of the WASM filesystem image.  This keeps the build prefix out of
# polymake.data: rattler-build classifies that archive as a text file and would
# otherwise rewrite those paths to the final install prefix, shrinking the
# archive while the file offsets in polymake.data.js stay unchanged, which
# corrupts every packed file after the first replaced path.  The modified files
# are backed up and restored after packing so the installed package keeps its
# normal relocatable prefix paths.
PACK_RESTORE_DIR="${SRC_DIR}/pack-restore"
rm -rf "${PACK_RESTORE_DIR}"
mkdir -p "${PACK_RESTORE_DIR}"
python3 - "${PREFIX}" "${PACK_RESTORE_DIR}" "${INSTALL_TOP}" "${INSTALL_ARCH}" <<'PY'
import os
import shutil
import stat
import sys

prefix, restore, install_top, install_arch = sys.argv[1:5]
prefix_bytes = prefix.encode()
replacements = [
    (install_top.encode(), b"/polymake/share"),
    (install_arch.encode(), b"/polymake/lib"),
    (os.path.join(prefix, "lib/perl5").encode(), b"/polymake/perl5"),
    (os.path.join(prefix, "share/singular").encode(), b"/polymake/singular"),
    (prefix_bytes, b"/polymake"),
]
for root in (install_top, install_arch,
             os.path.join(prefix, "lib/perl5"),
             os.path.join(prefix, "share/singular")):
    for dirpath, _dirnames, filenames in os.walk(root):
        for name in filenames:
            path = os.path.join(dirpath, name)
            if os.path.islink(path):
                continue
            try:
                with open(path, "rb") as f:
                    data = f.read()
            except OSError:
                continue
            if prefix_bytes not in data or b"\0" in data:
                continue
            new = data
            for old, repl in replacements:
                new = new.replace(old, repl)
            if new == data:
                continue
            backup = os.path.join(restore, os.path.relpath(path, prefix))
            os.makedirs(os.path.dirname(backup), exist_ok=True)
            with open(backup, "wb") as f:
                f.write(data)
            shutil.copystat(path, backup)
            mode = os.stat(path).st_mode
            os.chmod(path, mode | stat.S_IWUSR)
            with open(path, "wb") as f:
                f.write(new)
            os.chmod(path, mode)
PY

# Pack polymake rules, Perl libraries, and Singular resources into the WASM filesystem image.
python3 "${EMSCRIPTEN_DIR}/tools/file_packager.py" \
    "${PREFIX}/bin/polymake-wasm/polymake.data" \
    --preload "${INSTALL_TOP}@/polymake/share" \
    --preload "${INSTALL_ARCH}@/polymake/lib" \
    --preload "${PREFIX}/lib/perl5@/polymake/perl5" \
    --preload "${PREFIX}/share/singular@/polymake/singular" \
    --exclude '*/pod/*' '*.pod' '*/demo/*' '*.a' \
    --js-output="${PREFIX}/bin/polymake-wasm/polymake.data.js"

python3 - "${PREFIX}" "${PACK_RESTORE_DIR}" <<'PY'
import os
import shutil
import stat
import sys

prefix, restore = sys.argv[1:3]
for dirpath, _dirnames, filenames in os.walk(restore):
    for name in filenames:
        backup = os.path.join(dirpath, name)
        target = os.path.join(prefix, os.path.relpath(backup, restore))
        if os.path.exists(target):
            os.chmod(target, os.stat(target).st_mode | stat.S_IWUSR)
        shutil.copyfile(backup, target)
        shutil.copystat(backup, target)
PY
rm -rf "${PACK_RESTORE_DIR}"

# Recreate the target Perl search path inside the mounted WASM filesystem.
WASM_PERL5LIB=""
WASM_ROOT_PERL5LIB=""
perl_json_reachable=""
for perl_libdir in "$(target_perl_cfg sitearch)" "$(target_perl_cfg sitelib)" \
                   "${TARGET_PERL_ARCHLIB}" "${TARGET_PERL_PRIVLIB}"; do
    case "${perl_libdir}" in
        "${PREFIX}/lib/perl5/"*) ;;
        *) continue ;;
    esac
    [ -f "${perl_libdir}/JSON.pm" ] && perl_json_reachable=1
    PERL5LIB_TAIL="${perl_libdir#${PREFIX}/lib/perl5/}"
    WASM_PERL5LIB="${WASM_PERL5LIB}${WASM_PERL5LIB:+:}/polymake/perl5/${PERL5LIB_TAIL}"
    WASM_ROOT_PERL5LIB="${WASM_ROOT_PERL5LIB}${WASM_ROOT_PERL5LIB:+:}/lib/perl5/${PERL5LIB_TAIL}"
done

em++ -c "${RECIPE_DIR}/polymake_wasm_main.cc" -o polymake_wasm_main.o \
    -std=c++14 -DPOLYMAKE_DEBUG=0 \
    -DPOLYMAKE_WASM_PERL5LIB="\"${WASM_PERL5LIB}\"" \
    ${POLYMAKE_CXXFLAGS} \
    -I"${PREFIX}/include"

# Keep all application objects: their static constructors register polymake clients before main().
em++ -o "${PREFIX}/bin/polymake-wasm/polymake.js" \
    polymake_wasm_main.o \
    -Wl,--whole-archive \
    "${APP_ARCHIVES[@]}" \
    "${CALLABLE_ARCHIVE}" \
    -Wl,--no-whole-archive \
    ${NESTED_ARCHIVES[@]+"${NESTED_ARCHIVES[@]}"} \
    "${PERL_EXT_ARCHIVES[@]}" \
    "${TARGET_PERL_CORE}/libperl.a" \
    -L"${PREFIX}/lib" \
    ${BUNDLED_LDFLAGS} \
    ${BUNDLED_LIBS} \
    ${TOP_LIBS} \
    "${EM_LINK_FLAGS[@]}"

# Link the same core, application modules, embedded Perl and static
# dependencies into an Emscripten side module.  Embedders such as
# passagemath-polymake load this library from the Python runtime, where the conda
# packages are unpacked at the filesystem root (/share/polymake, /lib/polymake,
# /lib/perl5, /share/singular), and call the C API defined in
# polymake_wasm_main.cc.  The module must not link libc++/libc++abi or the other
# system libraries: those are provided by the Python runtime main module.
emcc -fPIC -c "${RECIPE_DIR}/polymake_wasm_stubs.c" -o "${SRC_DIR}/polymake_wasm_stubs_shared.o" \
    ${EM_TARGET_FLAGS} -DPOLYMAKE_WASM_SINGULAR_DIR='"/share/singular"'

em++ -c "${RECIPE_DIR}/polymake_wasm_main.cc" -o "${SRC_DIR}/polymake_wasm_lib.o" \
    -fPIC -std=c++14 -DPOLYMAKE_DEBUG=0 -DPOLYMAKE_WASM_LIBRARY \
    -DPOLYMAKE_WASM_INSTALL_TOP='"/share/polymake"' \
    -DPOLYMAKE_WASM_INSTALL_ARCH='"/lib/polymake"' \
    -DPOLYMAKE_WASM_PERL5LIB="\"${WASM_ROOT_PERL5LIB}\"" \
    ${POLYMAKE_CXXFLAGS} \
    -I"${PREFIX}/include"

SIDE_BUNDLED_LDFLAGS="$(printf '%s\n' "${BUNDLED_LDFLAGS}" | sed -E 's/-Wl,-rpath,[^ ]+//g')"
SIDE_BUNDLED_LIBS="$(printf '%s\n' "${BUNDLED_LIBS}" | sed -E 's/(^| )-l(dl|pthread)( |$)/ /g')"
SIDE_TOP_LIBS="$(printf '%s\n' "${TOP_LIBS}" \
    | sed -E -e 's#(^| )[^ ]*polymake_wasm_stubs\.o( |$)# #g' \
             -e 's/(^| )-lc[+][+]abi( |$)/ /g' \
             -e 's/(^| )-lc[+][+]( |$)/ /g' \
             -e 's/(^| )-l(dl|pthread)( |$)/ /g')"

em++ -o "${PREFIX}/lib/libpolymake-wasm.so" \
    "${SRC_DIR}/polymake_wasm_lib.o" \
    -Wl,--whole-archive \
    "${APP_ARCHIVES[@]}" \
    "${CALLABLE_ARCHIVE}" \
    -Wl,--no-whole-archive \
    ${NESTED_ARCHIVES[@]+"${NESTED_ARCHIVES[@]}"} \
    "${PERL_EXT_ARCHIVES[@]}" \
    "${TARGET_PERL_CORE}/libperl.a" \
    -L"${PREFIX}/lib" \
    ${SIDE_BUNDLED_LDFLAGS} \
    ${SIDE_BUNDLED_LIBS} \
    ${SIDE_TOP_LIBS} \
    "${SRC_DIR}/polymake_wasm_stubs_shared.o" \
    -O2 ${EM_ARCH_FLAGS} \
    -sSIDE_MODULE=2 \
    "-sEXPORTED_FUNCTIONS=['_polymake_init','_polymake_execute','_polymake_last_stdout','_polymake_last_stderr','_polymake_last_error','_polymake_greeting','_polymake_complete','_polymake_complete_offset','_polymake_complete_append','_polymake_complete_count','_polymake_complete_item','_polymake_context_help','_polymake_context_help_count','_polymake_context_help_item']" \
    -Wl,--allow-multiple-definition

if [ "${CALLABLE_ARCHIVE}" != "${PREFIX}/lib/libpolymake.a" ]; then
    mv "${CALLABLE_ARCHIVE}" "${PREFIX}/lib/libpolymake.a"
fi
find "${PREFIX}/lib" -maxdepth 1 \( -name 'libpolymake.so*' -o -name 'libpolymake-apps*' \) -delete

# `ninja install` installs the core system but not the perl-independent core archive,
# which is what a consumer of the callable library links together with libpolymake.a
# (and which this recipe's package_contents test expects).
cp build/Opt/lib/libpolymake-core.a "${PREFIX}/lib/"

# PKG_NAME is empty in the staging output that runs this script
LICENSE_DIR="${PREFIX}/share/licenses/polymake"
mkdir -p "${LICENSE_DIR}"
install -Dm644 "${SRC_DIR}/COPYING" "${LICENSE_DIR}/COPYING"

cp -a "$SRC_DIR"/web/* "$PREFIX/bin/polymake-wasm/"
