#!/usr/bin/env bash
# Links the installed libcanvas_host_c.a into a node program and drives it through the
# worker-side lifecycle against a simulated notebook page. wasm32 and wasm64 alike.
set -euxo pipefail

recipe_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
read -r -a cflags <<< "${CFLAGS:-}"

# OffscreenCanvas and the GL runtime are what a kernel links in for canvas-host.
em++ "${cflags[@]}" -std=c++23 -O1 -fPIC -fwasm-exceptions -sSUPPORT_LONGJMP=wasm \
    -I"$PREFIX/include" "$recipe_dir/runtime_test.cpp" "$PREFIX/lib/libcanvas_host_c.a" \
    -sERROR_ON_UNDEFINED_SYMBOLS=0 -sWARN_ON_UNDEFINED_SYMBOLS=0 \
    -sMODULARIZE=1 -sEXPORT_NAME=createRuntimeTest -sENVIRONMENT=node -sALLOW_MEMORY_GROWTH=1 \
    -sOFFSCREENCANVAS_SUPPORT=1 -sMAX_WEBGL_VERSION=2 -sFORCE_FILESYSTEM=1 \
    -sEXPORTED_RUNTIME_METHODS=FS,GL,UTF8ToString \
    -o runtime_test.js

output=$(timeout 120 node "$recipe_dir/runtime_test.cjs" ./runtime_test.js)
printf '%s\n' "$output"
[[ "$output" == *"all checks passed"* ]]
