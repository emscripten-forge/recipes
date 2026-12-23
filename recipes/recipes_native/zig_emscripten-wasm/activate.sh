#!/bin/bash

export ZIG_TARGET="@ZIG_TARGET@"

# Arguments for `zig build`, like CMAKE_ARGS. -Dtarget is understood by every
# build.zig that uses b.standardTargetOptions(). --search-prefix exposes
#  - the headers and libraries of the host environment, and
#  - Emscripten's sysroot, the only source of libc headers for C code (Zig ships
#    none for this target). Conda runs the activation script of emscripten-core,
#    which exports EMSCRIPTEN_FORGE_EMSDK_DIR, before this one (alphabetical order).
# zig build fails every compile step on a search prefix that does not exist, so
# only existing directories are added (PREFIX can be stale in an interactive shell).
export ZIG_ARGS="-Dtarget=${ZIG_TARGET}"
if [ -d "${PREFIX:-}" ]; then
    ZIG_ARGS="${ZIG_ARGS} --search-prefix ${PREFIX}"
fi
if [ -n "${EMSCRIPTEN_FORGE_EMSDK_DIR:-}" ] && [ -d "${EMSCRIPTEN_FORGE_EMSDK_DIR}/upstream/emscripten/cache/sysroot" ]; then
    ZIG_ARGS="${ZIG_ARGS} --search-prefix ${EMSCRIPTEN_FORGE_EMSDK_DIR}/upstream/emscripten/cache/sysroot"
fi

# Emscripten keeps nfds_t 32-bit on wasm64 (see poll.h in its sysroot) but Zig's
# std declares it as usize, so poll() is imported with the wrong signature by any
# code that uses it (std.debug.print, std.Io, ...): a side module then fails to
# load ("Import env.poll does not match the expected type") and a static link
# only warns. u32 is the right type on wasm32 as well.
# Zig 0.17.x and master (lib/std/os/emscripten.zig) still declare usize: drop
# this once that is fixed upstream.
# Rewritten through a new file, named after this shell so that concurrent
# activations do not share it, so hard links into the package cache stay intact.
_zig_std_emscripten="${CONDA_PREFIX:-}/lib/zig/std/os/emscripten.zig"
if [ -f "${_zig_std_emscripten}" ] && grep -q '^pub const nfds_t = usize;$' "${_zig_std_emscripten}"; then
    sed 's/^pub const nfds_t = usize;$/pub const nfds_t = u32;/' "${_zig_std_emscripten}" > "${_zig_std_emscripten}.tmp.$$" \
        && mv "${_zig_std_emscripten}.tmp.$$" "${_zig_std_emscripten}"
fi
unset _zig_std_emscripten
