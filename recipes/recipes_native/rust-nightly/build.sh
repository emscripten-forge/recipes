#!/bin/bash
# Build rustc + cargo + std (host, wasm32-unknown-emscripten, wasm64-unknown-emscripten)
# from the official rustc-nightly-src tarball and install them into $PREFIX.

set -euxo pipefail

export RUST_BACKTRACE=1

unset CC CXX AR RANLIB

export LD_LIBRARY_PATH="${PREFIX}/lib${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"

# Map the conda platform onto a Rust host triple (this is a native build).
case "${target_platform}" in
  linux-64)    host_triple="x86_64-unknown-linux-gnu" ;;
  linux-aarch64) host_triple="aarch64-unknown-linux-gnu" ;;
  osx-64)      host_triple="x86_64-apple-darwin" ;;
  osx-arm64)   host_triple="aarch64-apple-darwin" ;;
  *)
    echo "Unsupported target platform: ${target_platform}" >&2
    exit 1
    ;;
esac

sed -e "s|@HOST_TRIPLE@|${host_triple}|g" \
    -e "s|@CPU_COUNT@|${CPU_COUNT}|g" \
    -e "s|@BUILD_PREFIX@|${BUILD_PREFIX}|g" \
    -e "s|@PREFIX@|${PREFIX}|g" \
    "${RECIPE_DIR}/bootstrap.toml.in" > bootstrap.toml

if [[ "${target_platform}" == osx-* ]]; then
  export "CFLAGS_${host_triple//-/_}=-isystem ${PREFIX}/include"
  export OPENSSL_DIR="${PREFIX}"
fi

./x.py build --stage 2
./x.py install --stage 2 rustc cargo rust-src library/std

SYSROOT="$("${PREFIX}/bin/rustc" --print sysroot)"
GCC_LD_DIR="${SYSROOT}/lib/rustlib/${host_triple}/bin/gcc-ld"
mkdir -p "${GCC_LD_DIR}"
cp -a "${PREFIX}/bin/wasm-ld" "${GCC_LD_DIR}/wasm-ld"

for TASK in "activate" "deactivate"; do
    mkdir -p "${PREFIX}/etc/conda/${TASK}.d"
    cp "${RECIPE_DIR}/${TASK}.sh" "${PREFIX}/etc/conda/${TASK}.d/${TASK}_${PKG_NAME}.sh"
done
