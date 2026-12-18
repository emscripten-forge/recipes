#!/bin/bash
set -euxo pipefail

# maturin reads the target interpreter's sysconfigdata. For cross-compiled
# emscripten builds the host python cannot query it, so point maturin at the
# file the python-dev package ships.
export MATURIN_PYTHON_SYSCONFIGDATA_DIR="${PREFIX}/etc/conda/_sysconfigdata__emscripten_${target_platform#emscripten-}-emscripten.py"

"${PYTHON}" -m pip install . -vv ${PIP_ARGS}
