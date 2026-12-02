# Local builds

## `pixi`

To build a package locally, use [`pixi`](https://pixi.prefix.dev/latest/#installation).
Under the hood, `pixi` uses `rattler-build` to build the package.

```bash
# build for one platform
pixi run build-emscripten-wasm32-pkg recipes/recipes_wasm/regex
pixi run build-emscripten-wasm64-pkg recipes/recipes_wasm/regex

# or build for both platforms
pixi run build-emscripten-pkg recipes/recipes_wasm/regex
```

## `rattler-build`

We recommend using the `pixi` tasks above. If you want to call `rattler-build` directly, install it in an environment:

```bash
micromamba create -n emscripten-forge -c conda-forge rattler-build
micromamba activate emscripten-forge
```

Build the package:

```bash
rattler-build build \
    --recipe recipes/recipes_wasm/regex \
    --target-platform emscripten-wasm32 \
    -c https://prefix.dev/emscripten-forge/6x \
    -c conda-forge \
    -m variant.yaml
```

Use `--target-platform emscripten-wasm64` for a wasm64 build.
