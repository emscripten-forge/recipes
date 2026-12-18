#!/bin/bash
set -euxo pipefail

PROFILE_DIR=release
LINK_ARGS=(
    -C link-arg=--minify=0
    -C link-arg=-sALLOW_MEMORY_GROWTH=1
    -C link-arg=-sEXIT_RUNTIME=1
    -C link-arg=-sEXPORTED_FUNCTIONS=_main,_raise
    -C link-arg=-sEXPORTED_RUNTIME_METHODS=FS,ENV,PROXYFS,TTY
    -C link-arg=-sFORCE_FILESYSTEM=1
    -C link-arg=-sMODULARIZE=1
    -C link-arg=-sSTACK_SIZE=8MB
    -C link-arg=-sINITIAL_MEMORY=64MB
    -C link-arg=-lproxyfs.js
)
if [[ "${target_platform}" == emscripten-wasm64 ]]; then
    LINK_ARGS+=(-C link-arg=-sMEMORY64=1)
fi

# Copy the ignore crate pinned in Cargo.lock out of the cargo registry, patch it
# for single-threaded wasm traversal, and use it through [patch.crates-io].
cargo fetch --locked
IGNORE_DIR=$(ls -d "${CARGO_HOME:-$HOME/.cargo}"/registry/src/*/ignore-0.4.34 | head -1)
mkdir -p .vendor
cp -R "$IGNORE_DIR" .vendor/ignore
patch -p1 -d .vendor/ignore < "$RECIPE_DIR/patches/0003-ignore-single-threaded-walk-on-wasm.patch"
cat >> Cargo.toml <<'EOF'

[patch.crates-io]
ignore = { path = ".vendor/ignore" }
EOF

# CARGO_BUILD_TARGET is set by rust-nightly activation (wasm32/wasm64-unknown-emscripten).
# Do not pass --locked: the [patch.crates-io] path override changes ignore's lock entry.
# Link args go via `cargo rustc --` so they only apply to the ruff binary, not to
# dependency cdylibs (e.g. pep440_rs, libcst) that don't define _main.
cargo rustc -p ruff --bin ruff --release \
    --config 'profile.release.lto="thin"' \
    --config 'profile.release.opt-level="s"' \
    -- "${LINK_ARGS[@]}"

mkdir -p "$PREFIX/bin"
# cargo does not always copy the linked .wasm to the top-level output directory on wasm64.
OUT_DIR=$(dirname "$(find "target/${CARGO_BUILD_TARGET}/${PROFILE_DIR}" -name ruff.wasm | head -1)")
cp "$OUT_DIR/ruff.js" "$OUT_DIR/ruff.wasm" "$PREFIX/bin/"
