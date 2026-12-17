#!/bin/bash
set -euo pipefail

emcmake cmake ${CMAKE_ARGS} -S tests -B build_tests \
    -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_FIND_ROOT_PATH=$PREFIX \
    -DCMAKE_PREFIX_PATH=$PREFIX

emmake ninja -C build_tests

node build_tests/test_cxxopts.js
