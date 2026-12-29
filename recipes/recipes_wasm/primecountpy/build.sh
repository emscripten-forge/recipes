#!/usr/bin/env bash
set -euxo pipefail

# prefer_static: primecount.pc lists primesieve only in Requires.private.
# nodownload: fail instead of building the bundled primecount.
${PYTHON} -m pip install . ${PIP_ARGS} --no-build-isolation \
    -Csetup-args="--cross-file=$MESON_CROSS_PYTHON_FILE" \
    -Csetup-args="-Dprefer_static=true" \
    -Csetup-args="--wrap-mode=nodownload"
