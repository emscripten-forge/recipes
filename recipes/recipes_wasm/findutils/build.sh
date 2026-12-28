export EMCC_CFLAGS="${EMCC_CFLAGS} -Oz"

export CONFIG_LDFLAGS="\
    -sALLOW_MEMORY_GROWTH=1 \
    -sEXIT_RUNTIME=1 \
    -sEXPORTED_FUNCTIONS=_main,_raise \
    -sEXPORTED_RUNTIME_METHODS=FS,ENV,PROXYFS,TTY \
    -sFORCE_FILESYSTEM=1 \
    -sMODULARIZE=1 \
    -lproxyfs.js \
    "

emconfigure ./configure \
    --host=$HOST \
    LDFLAGS="$LDFLAGS $CONFIG_LDFLAGS"

emmake make EXEEXT=.js -j${CPU_COUNT} LDFLAGS=" \
    $LDFLAGS \
    $CONFIG_LDFLAGS \
    "

mkdir -p $PREFIX/bin
cp find/find.{js,wasm} $PREFIX/bin/
