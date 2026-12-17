#!/bin/bash
set -euxo pipefail

export CC_FOR_BUILD="$(command -v gcc)"
bash xhaskell/ghc/scripts/build-resources.sh \
  --output "$PREFIX/share/xeus-haskell/ghc" --build-dir "$PWD/ghc-build"
