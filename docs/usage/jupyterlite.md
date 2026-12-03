# JupyterLite-Xeus


## Installation

To consume emscripten-forge packages in a JupyterLite environment, the `jupyterlite_xeus` package needs to be installed. This can be done with `pip`

```bash
pip install jupyterlite_xeus
```
or with `micromamba`

```
micromamba install jupyterlite-xeus
```

## Usage

Emscripten-forge provides the following xeus kernels for JupyterLite:

- `xeus-python`
- `xeus-r`
- `xeus-octave`
- `xeus-lua`
- `xeus-cpp`
- `xeus-sqlite`
- `xeus-lfortran`
- `xeus-ocaml`
- `xeus-nelson`
- `xeus-haskell`
- `xeus-singular`
- `xeus-shakespearelang`

Custom packages can be added to any of these kernels as described below. The examples use `xeus-python`.

### From environment file

To load a kernel with a custom environment, create an `environment.yml` file in the JupyterLite build directory with the kernel and the desired dependencies. Here is an example with `xeus-python` and numpy as an additional dependency:

```yaml
name: xeus-lite-wasm
channels:
  - https://prefix.dev/emscripten-forge/6x
  - conda-forge
dependencies:
  - xeus-python
  - numpy
```

Then build JupyterLite. `jupyterlite-xeus` picks up `environment.yml` (or `environment.yaml`) automatically:

```bash
jupyter lite build
```

If the file has another name or path, pass it explicitly:

```bash
jupyter lite build --XeusAddon.environment_file=custom.yml
```

By default the environment is created for `emscripten-wasm32`. For wasm64, pass:

```bash
jupyter lite build --XeusAddon.platform=emscripten-wasm64
```

### From prefix

Create an environment with the desired packages. Here is an example with numpy as an additional dependency:

```bash
micromamba create -n myenv \
    --platform=emscripten-wasm32 \
    -c https://prefix.dev/emscripten-forge/6x \
    -c conda-forge \
    --yes \
    numpy pandas xeus-python
```

Use the following command to build JupyterLite:

```sh
jupyter lite build --XeusAddon.prefix=$MAMBA_ROOT_PREFIX/envs/myenv
```
