# Installing packages

Emscripten-forge packages are hosted on [prefix.dev](https://prefix.dev/groups/emscripten-forge).

## Install packages with micromamba

[micromamba](https://mamba.readthedocs.io/en/latest/installation/micromamba-installation.html#micromamba-installation) is recommended for installing packages from emscripten-forge.

Add the desired emscripten-forge channel (4x or 6x) to a conda configuration file, or pass it with `--channel` / `-c` when installing packages, e.g.:

```bash
micromamba create -n myenv \
    --platform=emscripten-wasm32 \
    -c https://prefix.dev/emscripten-forge/6x \
    -c conda-forge \
    --yes \
    python numpy scipy matplotlib
```

Use `--platform=emscripten-wasm64` for a wasm64 environment.

Noarch packages come from conda-forge. Packages compiled for `emscripten-wasm32` or `emscripten-wasm64` come from emscripten-forge. Do not mix `emscripten-forge/4x` and `emscripten-forge/6x` in the same environment.
