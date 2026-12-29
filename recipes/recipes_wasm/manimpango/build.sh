#!/bin/bash

set -ex

# setup.py asks pkg-config for pangocairo/pangofc, which resolves the whole
# static dependency chain (pango, pangoft2, cairo, harfbuzz, fontconfig,
# freetype, fribidi, glib, libffi, ...) into -l flags.
export PKG_CONFIG_PATH="$PREFIX/lib/pkgconfig:${PKG_CONFIG_PATH:-}"

# A Python extension is a side module (see cffi).
LDFLAGS="$LDFLAGS $EM_FORGE_SIDE_MODULE_LDFLAGS"
CFLAGS="$CFLAGS $EM_FORGE_SIDE_MODULE_CFLAGS"
# manimpango builds three extensions (cmanimpango, enums, _register_font) and
# each statically links its own pango/cairo/glib. Side modules resolve each
# other's symbols dynamically, so without -Bsymbolic cmanimpango's calls into
# pango bind to _register_font's copy, which has a different GType registry
# and therefore uninitialised interface vtables ("null function" traps).
# -Bsymbolic makes every copy bind to itself (same fix as pygame-ce's SDL2).
LDFLAGS="$LDFLAGS -Wl,-Bsymbolic"
export LDFLAGS CFLAGS

# wasm64: wasm-opt fails on a memory64 side module that carries EM_ASM data
# ("Fatal: Segment data not found between symbols __start_em_lib_deps ...").
# Without -O2 in EMCC_CFLAGS the link does not run it; the sources are still
# compiled optimized (see pygame-ce, which hits the same wasm-opt bug).
if [ "$target_platform" == "emscripten-wasm64" ]; then
    # setuptools passes both CFLAGS and LDFLAGS on the link line, and -O2
    # reaches it through all three, so strip it from each.
    export EMCC_CFLAGS="${EMCC_CFLAGS/-O2/}"
    CFLAGS="${CFLAGS/-O2/}"
    LDFLAGS="${LDFLAGS/-O2/}"
    export CFLAGS LDFLAGS
fi

${PYTHON} -m pip install . --prefix="$PREFIX" --no-deps --no-build-isolation -vv
