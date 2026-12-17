#!/bin/bash


CMAKE_ARGS="-DCMAKE_BUILD_WITH_INSTALL_RPATH=ON"
# Keep the dylink section: stripping makes the side modules unloadable.
${PYTHON} -m pip install . -Cinstall.strip=false
