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
    --build=$BUILD \
    --host=$HOST \
    --disable-acl \
    --disable-i18n \
    --disable-nls \
    --disable-threads \
    LDFLAGS="$LDFLAGS $CONFIG_LDFLAGS"

emmake make sed/sed.js  LDFLAGS="$LDFLAGS $CONFIG_LDFLAGS" EXEEXT=.js

mkdir -p $PREFIX/bin
cp sed/sed.{js,wasm} $PREFIX/bin/
