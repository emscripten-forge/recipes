#!/bin/bash
set -e

# OpenGL ES 3 / WebGL2: GLSL ES 3.00 (#version 300 es) shaders; needs a WebGL2
# context (the main module linked with -sMAX_WEBGL_VERSION=2, e.g. the pyjs runtime).
# HDR images (.hdr, float data) are off by default in raylib's config.h: on here
# (stb_image's HDR loader, a few KB), e.g. for skyboxes from HDR panoramas
for src in rcore rshapes rtextures rtext rmodels; do
    emcc -c src/${src}.c -Os -Wall -fPIC -DPLATFORM_WEB -DGRAPHICS_API_OPENGL_ES3 -DSUPPORT_FILEFORMAT_HDR=1
done
emcc -c src/raudio.c -Os -Wall -fPIC -DPLATFORM_WEB

emar rcs libraylib.a rcore.o rshapes.o rtextures.o rtext.o rmodels.o raudio.o

mkdir -p $PREFIX/lib
mkdir -p $PREFIX/include

cp libraylib.a $PREFIX/lib
cp src/*.h $PREFIX/include
