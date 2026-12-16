#!/bin/bash
set -euxo pipefail

# maturin reads the target interpreter's sysconfigdata. For cross-compiled
# emscripten builds the host python cannot query it, so point maturin at the
# file the python-dev package ships.
export MATURIN_PYTHON_SYSCONFIGDATA_DIR="${PREFIX}/etc/conda/_sysconfigdata__emscripten_${target_platform#emscripten-}-emscripten.py"
# Rust's linker driver does not add the host prefix's static libraries; the
# forge's rust-nightly expects them on the link line explicitly.
export RUSTFLAGS="${RUSTFLAGS:-} -L${PREFIX}/lib -Z link-native-libraries=yes"

"${PYTHON}" -m pip install . -vv ${PIP_ARGS}
