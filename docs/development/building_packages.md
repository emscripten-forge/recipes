# Building packages

## pixi

To build a package locally, use [`pixi`](https://pixi.prefix.dev/latest/#installation).
Under the hood, `pixi` uses `rattler-build` to build the package.

Build a native package (for example a toolchain recipe under `recipes/recipes_native/`), where the target platform is the host platform:

```bash
pixi run build-native-pkg recipes/recipes_native/cross-python
```

Build a wasm package for a specific target platform:

```bash
pixi run build-wasm32-pkg recipes/recipes_wasm/regex
pixi run build-wasm64-pkg recipes/recipes_wasm/regex
```

Or build for both platforms at once:

```bash
pixi run build-wasm-pkg recipes/recipes_wasm/regex
```

## Linting

Lint a recipe with the `lint-pkg` task:

```bash
# a single recipe (recipe.yaml file or recipe directory)
pixi run -e lint-env lint-pkg recipes/recipes_wasm/regex/
```

Linting validates the recipe metadata against the `emci` schema and fails (non-zero exit) if any recipe is invalid. Run it before opening a pull request.

## rattler-build

Prefer the `pixi` tasks above. To call `rattler-build` directly, install it in an environment:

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
