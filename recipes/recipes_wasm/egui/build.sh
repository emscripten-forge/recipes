#!/usr/bin/env bash
set -euxo pipefail

# eframe's web backend relies on wasm-bindgen, which targets wasm32-unknown-unknown
# (not wasm32-unknown-emscripten), so the output is a standalone web bundle.
rustup target add wasm32-unknown-unknown

# Must match the wasm-bindgen version in Cargo.lock (see scripts/setup_web.sh)
WBG_VERSION=$(sed -n 's/.*wasm-bindgen-cli v\([0-9.]*\).*/\1/p' scripts/setup_web.sh | head -1)
cargo install wasm-bindgen-cli --version "${WBG_VERSION}" --locked --root "${SRC_DIR}/_tools"

(cd crates/egui_demo_app &&
  cargo build --release --lib --target wasm32-unknown-unknown \
    --no-default-features --features web_app,wgpu)

"${SRC_DIR}/_tools/bin/wasm-bindgen" \
  target/wasm32-unknown-unknown/release/egui_demo_app.wasm \
  --out-dir web_demo --out-name egui_demo_app --no-modules --no-typescript

mkdir -p "${PREFIX}/share/egui"
cp web_demo/* "${PREFIX}/share/egui/"
