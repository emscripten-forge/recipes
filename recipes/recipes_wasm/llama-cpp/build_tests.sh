#!/bin/bash
set -euo pipefail

emcmake cmake -S tests -B build_tests \
  -G Ninja \
  ${CMAKE_ARGS} \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_PREFIX_PATH="${PREFIX}" \
  -DCMAKE_FIND_ROOT_PATH="${PREFIX}" \
  -DCMAKE_FIND_ROOT_PATH_MODE_PACKAGE=BOTH \
  -DCMAKE_FIND_ROOT_PATH_MODE_INCLUDE=BOTH

emmake ninja -C build_tests

node build_tests/test_llama.js "$(pwd)/models/ggml-vocab-llama-spm.gguf"
