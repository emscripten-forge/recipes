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

# Use vendored oniguruma for regex support.
# Setting PTHREAD_CFLAGS and PTHREAD_LIBS to non-empty values prevents use of pthreads.
emconfigure ./configure \
    --build=$BUILD \
    --host=$HOST \
    --disable-shared \
    --disable-docs \
    --enable-static \
    --with-oniguruma=builtin \
    LDFLAGS="$LDFLAGS $CONFIG_LDFLAGS" \
    PTHREAD_CFLAGS=" " \
    PTHREAD_LIBS=" "

emmake make EXEEXT=.js -j$CPU_COUNT LDFLAGS="$LDFLAGS $CONFIG_LDFLAGS"

mkdir -p $PREFIX/bin
cp jq.{js,wasm} $PREFIX/bin/
