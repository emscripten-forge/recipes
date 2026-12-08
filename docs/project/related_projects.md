# Related Projects

## Pyodide

[Pyodide](https://pyodide.org/en/stable/) is a Python distribution for the browser and Node.js based on WebAssembly. Emscripten-forge would not have been possible without the pioneering work of the Pyodide team. Many aspects of this project are heavily inspired by Pyodide, including build scripts and patches taken from Pyodide packages.

## pyjs

[pyjs](https://emscripten-forge.github.io/pyjs/) is a Python ↔ JavaScript FFI for WebAssembly (CPython compiled with Emscripten, for wasm32 and wasm64). Its API follows [PEP 818](https://peps.python.org/pep-0818/) and Pyodide, so code written for Pyodide often runs unchanged.

## empack

[empack](https://github.com/emscripten-forge/empack) packs a conda / mamba environment into a JavaScript and WebAssembly bundle that can be loaded in the browser.

## pyjs-code-runner

[pyjs-code-runner](https://github.com/emscripten-forge/pyjs-code-runner) is a driver to run Python code from an emscripten-forge environment in a wasm runtime, almost like running vanilla Python. It is still used by some workflows; recipe tests more often use `pytester`, `generic-testing`, and related helpers today.

## JupyterLite

[JupyterLite](https://jupyterlite.readthedocs.io/en/stable/) is a JupyterLab distribution that runs entirely in the browser, built from JupyterLab components and extensions.

## JupyterLite Xeus

[jupyterlite-xeus](https://jupyterlite-xeus.readthedocs.io/en/stable/) is a JupyterLite extension that loads xeus kernels and packages from emscripten-forge into a JupyterLite deployment. See also the [usage guide](../usage/jupyterlite.md).

## rattler-build

[rattler-build](https://rattler-build.prefix.dev/latest/) is used to build emscripten-forge packages from `recipe.yaml` files.

## pixi

[pixi](https://pixi.sh/latest/) is a package management tool for developers.
Emscripten-forge uses pixi tasks for local recipe builds; see [Local builds](../development/building_packages.md).

## prefix.dev

Emscripten-forge packages are hosted on [prefix.dev](https://prefix.dev/groups/emscripten-forge), including the [`6x`](https://prefix.dev/channels/@emscripten-forge/6x) and [`4x`](https://prefix.dev/channels/@emscripten-forge/4x) channels.
