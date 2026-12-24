#!/bin/bash
set -ex

# cffi resolves webgpu with dlsym, but most of emdawnwebgpu is a JS library: it is only
# linked (and visible to dlsym) when listed here, and dlsym needs each wasm signature.
embuilder build emdawnwebgpu
H=$(em-config CACHE)/ports/emdawnwebgpu/emdawnwebgpu_pkg/webgpu/include/webgpu/webgpu.h
{ echo _main; sed -nE 's/^WGPU_EXPORT .* (wgpu[A-Za-z0-9]+)\(.*/_\1/p' $H; } > exports.txt
$BUILD_PREFIX/bin/python3 gen_sigs.py $H > sigs.js

if [ "$target_platform" == "emscripten-wasm64" ]; then
    MAXIMUM_MEMORY=16GB
else
    MAXIMUM_MEMORY=4GB
fi

PYLIB=$PREFIX/lib/python${PY_VER}
mkdir -p $PREFIX/bin $PREFIX/share/python-webgpu

em++ main.cpp -o python-webgpu.js \
    -I$PREFIX/include -I$PREFIX/include/python${PY_VER} \
    --use-port=emdawnwebgpu -sEXPORTED_FUNCTIONS=@exports.txt --pre-js sigs.js \
    -O2 -fwasm-exceptions -sSUPPORT_LONGJMP \
    -sMAIN_MODULE=1 -sJSPI -sJSPI_EXPORTS=run_main -sALLOW_TABLE_GROWTH -sALLOW_MEMORY_GROWTH \
    -sSTACK_SIZE=32mb -sINITIAL_MEMORY=64MB -sMAXIMUM_MEMORY=$MAXIMUM_MEMORY \
    -sENVIRONMENT=web -sMODULARIZE -sEXPORT_NAME=createPythonWebGPU -sFORCE_FILESYSTEM \
    -sEXPORTED_RUNTIME_METHODS=FS,addRunDependency,removeRunDependency \
    --preload-file $PYLIB@/lib/python${PY_VER} \
    --exclude-file '*__pycache__*' \
    --exclude-file "*/lib/python${PY_VER}/test/*" \
    --exclude-file "*/lib/python${PY_VER}/idlelib/*" \
    --exclude-file "*/lib/python${PY_VER}/tkinter/*" \
    --exclude-file "*/lib/python${PY_VER}/site-packages/*" \
    $PYLIB/static/lib*.a $PREFIX/lib/lib{bz2,z,sqlite3,ffi,zstd,ssl,crypto,lzma}.a \
    $PREFIX/lib/libpython${PY_VER}.a

cp python-webgpu.{js,wasm,data} $PREFIX/bin/
cp index.html $PREFIX/share/python-webgpu/
install -m 755 python-webgpu-site python-webgpu-run $PREFIX/bin/
