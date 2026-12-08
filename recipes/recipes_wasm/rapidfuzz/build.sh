#!/bin/bash


CMAKE_ARGS="-DCMAKE_BUILD_WITH_INSTALL_RPATH=ON"
# Stripping can reorder wasm sections and break dynamic loading.
${PYTHON} -m pip install . -Cinstall.strip=false
