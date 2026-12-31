
mkdir build
cd build

# libxeus.so is a side module on the call path from the kernel dispatch into
# Python.  When GAP's GASMAN suspends via emscripten_scan_registers(), the
# asyncify unwind passes through libxeus.so; it must therefore be
# instrumented too, and its imports from the main module must be treated as
# potentially suspending.
# Configure step
emcmake cmake ${CMAKE_ARGS} .. \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_PREFIX_PATH=$PREFIX \
    -DCMAKE_INSTALL_PREFIX=$PREFIX \
    -DCMAKE_FIND_ROOT_PATH=$PREFIX \
    -DXEUS_BUILD_SHARED_LIBS=ON \
    -DXEUS_BUILD_STATIC_LIBS=OFF \
    -DCMAKE_SHARED_LINKER_FLAGS="-sASYNCIFY=1 -sASYNCIFY_IMPORTS=env.*"

# Build & Install step
emmake make -j8 install
