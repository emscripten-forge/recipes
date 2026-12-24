#!/bin/bash
# Builds both outputs of the recipe: BUILD_SHARED_LIBS=ON packages canvas-host,
# OFF packages canvas-host-static.
set -euxo pipefail

# The browser runtime is TypeScript embedded into the library; the compiler comes
# from js/package-lock.json.
(cd js && npm ci --no-audit --no-fund)

emcmake cmake ${CMAKE_ARGS} -S . -B build -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCANVAS_HOST_BUILD_C_API=ON \
    -DCANVAS_HOST_BUILD_JS=ON \
    -DCANVAS_HOST_MINIFY=OFF \
    -DCANVAS_HOST_BUILD_TESTS=OFF

ninja -C build install

if [[ "${BUILD_SHARED_LIBS}" == "ON" ]]; then
    # canvas_host_c is a STATIC CMake target, so link the side module from the
    # archive. EMCC_CFLAGS already carries the forge's exception-handling flags.
    emcc -Wl,--whole-archive "${PREFIX}/lib/libcanvas_host_c.a" -Wl,--no-whole-archive \
        ${EM_FORGE_SIDE_MODULE_LDFLAGS} \
        -o "${PREFIX}/lib/libcanvas_host_c.so"

    # The archive and the CMake package that points at it belong to canvas-host-static.
    rm -r "${PREFIX}/lib/libcanvas_host_c.a" "${PREFIX}/lib/cmake/canvas-host"
fi
