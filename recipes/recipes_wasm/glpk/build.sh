#!/bin/bash

CFLAGS="-fPIC" emconfigure ./configure  --prefix=$PREFIX --host="${HOST}"
emmake make -j ${CPU_COUNT:-3} install


rm -r $PREFIX/bin/glpsol
