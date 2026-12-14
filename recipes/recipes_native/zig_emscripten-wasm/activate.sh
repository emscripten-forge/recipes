#!/bin/bash

export ZIG_TARGET="@ZIG_TARGET@"

# Arguments for `zig build`, like CMAKE_ARGS. -Dtarget is understood by every
# build.zig that uses b.standardTargetOptions(); --search-prefix exposes the
# headers and libraries of the host environment.
export ZIG_ARGS="-Dtarget=${ZIG_TARGET}"
if [[ -n "${PREFIX:-}" ]]; then
    export ZIG_ARGS="${ZIG_ARGS} --search-prefix ${PREFIX}"
fi

# Emscripten keeps nfds_t 32-bit on wasm64 (see poll.h in its sysroot) but Zig's
# std declares it as usize, so any std code that reaches poll() (std.debug.print,
# std.Io, ...) fails to instantiate. u32 is the right type on wasm32 as well.
# Rewritten through a new file so hard links into the package cache stay intact.
# Drop once fixed upstream.
_zig_std_emscripten="${CONDA_PREFIX:-}/lib/zig/std/os/emscripten.zig"
if [[ -f "${_zig_std_emscripten}" ]] && grep -q '^pub const nfds_t = usize;$' "${_zig_std_emscripten}"; then
    sed 's/^pub const nfds_t = usize;$/pub const nfds_t = u32;/' "${_zig_std_emscripten}" > "${_zig_std_emscripten}.tmp" \
        && mv "${_zig_std_emscripten}.tmp" "${_zig_std_emscripten}"
fi
unset _zig_std_emscripten
