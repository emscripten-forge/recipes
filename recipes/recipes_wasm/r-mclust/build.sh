#!/bin/bash

set -eux

################################################################################
# Patched LLVM + Flang toolchain
################################################################################

export LLVM_DIR="$BUILD_PREFIX/lib/llvm-toolchain"
export PATH="$LLVM_DIR/bin:$PATH"

# Remove the link to Emscripten's wasm-ld
rm $BUILD_PREFIX/bin/wasm-ld
ln -s $LLVM_DIR/bin/lld $BUILD_PREFIX/bin/wasm-ld

# Set flags (same as Flang's activation script)
export EM_LLVM_ROOT=$LLVM_DIR
export FLANG=$LLVM_DIR/bin/flang
export FC=$FLANG
export F77=$FLANG
export F90=$FLANG
export F95=$FLANG
export F18=$FLANG
export FFLAGS="--target=${HOST}"
export FPICFLAGS="-fPIC"
export FCLIBS="-lflang_rt.runtime"

################################################################################

$R CMD INSTALL $R_ARGS .