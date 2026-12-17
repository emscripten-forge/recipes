#!/usr/bin/env bash
set -euxo pipefail

# eframe's web backend relies on wasm-bindgen, which targets wasm32-unknown-unknown
# (not wasm32-unknown-emscripten), so the output is a standalone web bundle.
# Build with the conda-forge `rust` + `rust-std-wasm32-unknown-unknown` packages
# and hide the host's rustup, which would honour upstream's `rust-toolchain` pin.
export PATH=$(echo "$PATH" | tr ':' '\n' | grep -v "\.cargo/bin" | grep -v "\.rustup" | tr '\n' ':' | sed 's/:$//')

# Must match the wasm-bindgen version in Cargo.lock (see scripts/setup_web.sh).
# Use the prebuilt host binary rather than `cargo install`, which is slow and
# would pick up the emscripten target of the build environment.
WBG_VERSION=$(sed -n 's/.*wasm-bindgen-cli v\([0-9.]*\).*/\1/p' scripts/setup_web.sh | head -1)
mkdir -p "${SRC_DIR}/_tools"
curl -sL "https://github.com/wasm-bindgen/wasm-bindgen/releases/download/${WBG_VERSION}/wasm-bindgen-${WBG_VERSION}-x86_64-unknown-linux-musl.tar.gz" \
  | tar xz --strip-components=1 -C "${SRC_DIR}/_tools"

(cd crates/egui_demo_app &&
  cargo build --release --lib --target wasm32-unknown-unknown \
    --no-default-features --features web_app,wgpu)

"${SRC_DIR}/_tools/wasm-bindgen" \
  target/wasm32-unknown-unknown/release/egui_demo_app.wasm \
  --out-dir web_demo --out-name egui_demo_app --no-modules --no-typescript

mkdir -p "${PREFIX}/share/egui"
cp web_demo/* "${PREFIX}/share/egui/"
