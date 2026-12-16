#!/bin/bash
# Build a Zig library for the emscripten target through `zig build ${ZIG_ARGS}`
# and run it both statically linked and as a dlopen()ed side module.
set -euxo pipefail

case "${ZIG_TARGET}" in
    wasm32-emscripten|wasm64-emscripten) ;;
    *) echo "unexpected ZIG_TARGET=${ZIG_TARGET}" >&2; exit 1 ;;
esac
# must agree with the emscripten compiler package (wasm64 needs -m64, from EMCC_CFLAGS)
test "${ZIG_TARGET%-emscripten}-unknown-emscripten" = "${HOST}"

export ZIG_GLOBAL_CACHE_DIR="${PWD}/.zig-global-cache"
cp tests/build.zig tests/lib.zig tests/c_part.c tests/main.c .

# the C part needs Emscripten's libc headers, which ZIG_ARGS provides through its sysroot
# prefix; that relies on emscripten-core being activated before this package
[[ "${ZIG_ARGS}" == *"/cache/sysroot"* ]] || { echo "ZIG_ARGS lacks Emscripten's sysroot: ${ZIG_ARGS}" >&2; exit 1; }
zig build ${ZIG_ARGS} -Doptimize=ReleaseSmall --prefix "${PWD}/out"
test -s out/lib/libzigtest.a

check() {
    output=$(node "$1" 2>&1) || { printf '%s\n' "${output}"; exit 1; }
    printf '%s\n' "${output}"
    [[ "${output}" == *"zig_add=42"* ]]
    [[ "${output}" == *"zig says 7"* ]]
    [[ "${output}" == *"zig_alloc_roundtrip=7"* ]]
    [[ "${output}" == *"zig_c_roundtrip=5"* ]]
}

# static: the archive is linked straight into the executable
emcc -O2 main.c out/lib/libzigtest.a -sEXIT_RUNTIME=1 -o static.js
check static.js

# shared: emcc turns the archive into a side module that is loaded at run time
emcc -O2 -shared -Wl,--whole-archive out/lib/libzigtest.a -Wl,--no-whole-archive -o libzigtest.so
emcc -O2 -DTEST_DYNAMIC main.c -sMAIN_MODULE=1 --preload-file libzigtest.so@/libzigtest.so \
    -sEXIT_RUNTIME=1 -o dynamic.js
check dynamic.js
