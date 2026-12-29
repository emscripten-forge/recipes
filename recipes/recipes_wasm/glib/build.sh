#!/bin/bash

set -ex

# From https://gist.github.com/kleisauke/acfa1c09522705efa5eb0541d2d00887

# libffi-static ships no pkg-config file, so meson falls back to the build
# env's native libffi (3.7.0, no wasm headers) and gobject-2.0.pc's
# `Requires: libffi` would be unresolvable for pango. Ship a relocatable one.
mkdir -p "$PREFIX/lib/pkgconfig"
cat > "$PREFIX/lib/pkgconfig/libffi.pc" <<'EOF'
prefix=${pcfiledir}/../..
libdir=${prefix}/lib
includedir=${prefix}/include

Name: libffi
Description: Library supporting Foreign Function Interfaces
Version: 3.8.0
Libs: -L${libdir} -lffi
Cflags: -I${includedir}
EOF
export PKG_CONFIG_PATH="$PREFIX/lib/pkgconfig"

meson_config_args=(
    -Dintrospection=disabled
    -Dselinux=disabled
    -Dlibmount=disabled
    -Dnls=disabled
    -Dxattr=false
    -Dtests=false
    -Dglib_assert=false
    -Dglib_checks=false
)

meson setup builddir \
    "${meson_config_args[@]}" \
    --prefix=$PREFIX \
    --cross-file=$MESON_CROSS_FILE \
    --default-library=static \
    --prefer-static \
    --buildtype=release

# Install every tag (not just 'devel'): pango runs glib-mkenums at build time
# and that python tool is tagged 'bin-devel'
meson install -C builddir

# The gdb auto-load helper is installed under share/gdb/auto-load/<build
# prefix>/ and is useless for a wasm build (generic-testing also refuses it)
rm -rf "$PREFIX/share/gdb"

# meson's dependency('threads') puts -pthread (and emscripten's
# -sPTHREAD_POOL_SIZE) into the .pc files. Everything here is single-threaded,
# so strip them; otherwise every consumer compiles with +atomics.
sed -i.bak 's/ -pthread//g; s/ -sPTHREAD_POOL_SIZE=[0-9]*//g' \
    "$PREFIX"/lib/pkgconfig/*.pc
rm -f "$PREFIX"/lib/pkgconfig/*.pc.bak
