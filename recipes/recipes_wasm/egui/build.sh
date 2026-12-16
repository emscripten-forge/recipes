#!/usr/bin/env bash
set -euxo pipefail

# eframe's web backend relies on wasm-bindgen, which targets wasm32-unknown-unknown
# (not wasm32-unknown-emscripten), so the output is a standalone web bundle.
# Use the environment's rust-nightly rather than the toolchain pinned by upstream
rm -f rust-toolchain rust-toolchain.toml
rustup target add wasm32-unknown-unknown

# Must match the wasm-bindgen version in Cargo.lock (see scripts/setup_web.sh).
# Use the prebuilt host binary: `cargo install` would compile for the emscripten
# target configured by the build environment and fail (ring/rustls).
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
