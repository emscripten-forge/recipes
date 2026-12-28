#!/bin/bash
set -euxo pipefail

export MATURIN_PYTHON_SYSCONFIGDATA_DIR="${PREFIX}/etc/conda/_sysconfigdata__emscripten_${target_platform#emscripten-}-emscripten.py"
export PYO3_USE_ABI3_FORWARD_COMPATIBILITY=1
# Emscripten has no worker threads: build the engine without its `threads`
# feature; the extension runs each call on the calling thread.
export MATURIN_PEP517_ARGS="--no-default-features --features cofactors,checker"

cd python
"${PYTHON}" -m pip install . ${PIP_ARGS} -vvv
