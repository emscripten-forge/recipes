#!/bin/bash

set -ex

# pango's meson build pulls in 'threads' through glib's .pc and would then add
# -pthread, which is not allowed here. glib itself is built and used without
# threads, so make the lookup fail on purpose.
export CFLAGS="$CFLAGS -D_GNU_SOURCE"

meson_config_args=(
    -Ddocumentation=false
    -Dgtk_doc=false
    -Dman-pages=false
    -Dintrospection=disabled
    -Dbuild-testsuite=false
    -Dbuild-examples=false
    -Dlibthai=disabled
    -Dxft=disabled
    -Dsysprof=disabled
    -Dcairo=enabled
    -Dfontconfig=enabled
    -Dfreetype=enabled
)

meson setup builddir \
    "${meson_config_args[@]}" \
    --prefix=$PREFIX \
    --buildtype=release \
    --default-library=static \
    --prefer-static \
    --wrap-mode=nofallback \
    --cross-file=$MESON_CROSS_FILE

ninja -v -C builddir -j ${CPU_COUNT}
ninja -C builddir install -j ${CPU_COUNT}
