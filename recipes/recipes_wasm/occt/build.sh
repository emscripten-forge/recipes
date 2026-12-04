#!/bin/bash
set -euxo pipefail

# Static toolkits only: the single consumer (gmsh) links them into its
# SIDE_MODULE. Only gmsh's STEP/IGES toolkits are added on top of the three
# geometry modules, so no OpenGL / Draw / Tcl / VTK toolkit is configured.
TOOLKITS="TKDESTEP;TKDEIGES"  # their dependencies (TKXCAF, TKV3d, ...) are pulled in by OCCT

cmake -S . -B build -G Ninja ${CMAKE_ARGS} \
    -DCMAKE_BUILD_TYPE=Release \
    -DBUILD_LIBRARY_TYPE=Static \
    -DBUILD_MODULE_FoundationClasses=ON \
    -DBUILD_MODULE_ModelingData=ON \
    -DBUILD_MODULE_ModelingAlgorithms=ON \
    -DBUILD_MODULE_Visualization=OFF \
    -DBUILD_MODULE_ApplicationFramework=OFF \
    -DBUILD_MODULE_DataExchange=OFF \
    -DBUILD_MODULE_Draw=OFF \
    -DBUILD_MODULE_DETools=OFF \
    -DBUILD_ADDITIONAL_TOOLKITS="${TOOLKITS}" \
    -DBUILD_DOC_Overview=OFF \
    -DBUILD_SAMPLES_QT=OFF \
    -DBUILD_Inspector=OFF \
    -DUSE_FREETYPE=ON \
    -D3RDPARTY_FREETYPE_DIR=${PREFIX} \
    -DUSE_TK=OFF \
    -DUSE_TCL=OFF \
    -DUSE_XLIB=OFF \
    -DUSE_OPENGL=OFF \
    -DUSE_GLES2=OFF \
    -DUSE_FREEIMAGE=OFF \
    -DUSE_FFMPEG=OFF \
    -DUSE_OPENVR=OFF \
    -DUSE_RAPIDJSON=OFF \
    -DUSE_DRACO=OFF \
    -DUSE_TBB=OFF \
    -DUSE_VTK=OFF \
    -DINSTALL_DIR_LAYOUT=Unix \
    -DINSTALL_DIR=${PREFIX}

ninja -C build -j${CPU_COUNT}
ninja -C build install
