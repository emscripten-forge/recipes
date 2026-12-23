set -euo pipefail

# Link the public F3D API against the packaged archives.
#
# The link allows undefined GL symbols on purpose. OpenGL ES 3.0 entry points
# such as glGenQueries, glGetStringi, and glDrawRangeElements are not provided
# by Emscripten's WebGL2 library, so a browser build resolves them from its own
# GL layer and the real embedder links with -sERROR_ON_UNDEFINED_SYMBOLS=0.
# Requiring them here would test WebGL coverage, not this package.
em++ -std=c++17 test_api.cpp \
    -I "${PREFIX}/include" \
    -isystem "${PREFIX}"/include/vtk-* \
    -fwasm-exceptions \
    -sSUPPORT_LONGJMP=wasm \
    -sERROR_ON_UNDEFINED_SYMBOLS=0 \
    -Wl,--whole-archive \
    "${PREFIX}"/lib/*.a \
    -Wl,--no-whole-archive \
    "${PREFIX}"/lib/libvtk*.a \
    -o api_check.js

# The link above proves the headers and archives fit together. It does not prove
# the symbols a consumer calls were kept, because a static archive only
# contributes the members the linker pulls in, so check them explicitly.
for symbol in \
    _ZN3f3d6engine6createEb \
    _ZN3f3d6engine15autoloadPluginsEv \
    _ZN3f3d3log14setUseColoringEb \
    _ZN3f3d6engine10getOptionsEv \
    _ZN3f3d6engine8getSceneEv \
    _ZN3f3d6engine13getInteractorEv
do
    if ! "${NM:-llvm-nm}" --defined-only "${PREFIX}"/lib/*.a 2>/dev/null | grep " ${symbol}\$" >/dev/null; then
        echo "error: ${symbol} is not defined by the packaged archives" >&2
        exit 1
    fi
done

echo "f3d package links and defines the public API"
