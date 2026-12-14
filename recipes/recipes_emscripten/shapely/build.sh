#!/bin/bash

cp $RECIPE_DIR/emscripten.meson.cross $SRC_DIR
echo "python = '${PYTHON}'" >> $SRC_DIR/emscripten.meson.cross

# Cross builds do not inherit PKG_CONFIG_PATH; point Meson at geos and numpy.pc
cat >> $SRC_DIR/emscripten.meson.cross <<EOF

[built-in options]
pkg_config_path = ['$PREFIX/lib/pkgconfig', '$PREFIX/lib/python$PY_VER/site-packages/numpy/_core/lib/pkgconfig']
EOF

${PYTHON} -m pip install . -vv --no-binary shapely --no-build-isolation \
    -Csetup-args="--cross-file=$SRC_DIR/emscripten.meson.cross"
