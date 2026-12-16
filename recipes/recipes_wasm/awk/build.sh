export EMCC_CFLAGS="$EMCC_CFLAGS -Oz"

HOSTCC=${CC_FOR_BUILD:-gcc}

# awk's makefile hardcodes a -O2

emmake make -j${CPU_COUNT} \
    HOSTCC="$HOSTCC" \
    CC="$CC" \
    CFLAGS="$CFLAGS -Oz" \
    ALLOC="\
    -o awk.js \
    -sMODULARIZE=1 \
    -sEXIT_RUNTIME=1 \
    -sALLOW_MEMORY_GROWTH=1 \
    -sEXPORTED_FUNCTIONS=_main,_raise \
    -sEXPORTED_RUNTIME_METHODS=FS,ENV,PROXYFS,TTY \
    -sFORCE_FILESYSTEM=1 \
    -lproxyfs.js \
    "

mkdir -p $PREFIX/bin
cp awk.js $PREFIX/bin/
cp awk.wasm $PREFIX/bin/
