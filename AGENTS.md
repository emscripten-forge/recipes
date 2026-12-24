# AGENTS.md

Emscripten-forge is a conda package repository targeting the `emscripten-wasm32`
and `emscripten-wasm64` platforms (WebAssembly). Environments are managed with
`pixi`; packages are built with `rattler-build`.

This file is the canonical agent guidance for the repo. Process details live in `docs/`
(Sphinx) and are the source of truth, but where the docs lag the code/recipes,
this file (checked against `pixi.toml`, `variant.yaml`, `emci/`, and
example recipes) wins - notable cases are called out inline.

## Repository layout

- `recipes/recipes_wasm/` - wasm packages for `emscripten-wasm32` and `emscripten-wasm64` (add new recipes here; each holds `recipe.yaml`, `build.sh`, patches, tests)
- `recipes/recipes_emscripten/` - legacy, unmigrated 4x recipes; do not add new ones here. When migrating one, move (not copy) it to `recipes_wasm/` and delete the old dir.
- `recipes/recipes_native/` - native toolchain/bootstrap packages (compiler, `cross-python`, `cross-r-base`, `generic-testing`, `pytester`, testers, ...)
- `emci/` - CI tooling: lint, migrate, upload, bot (see `emci/README.md`)
- `docs/` - Sphinx documentation (`docs/development/` has the workflow guides)
- `variant.yaml` - rattler-build variant matrix / global pins
- `pixi.toml` - pixi environments and build tasks

## Commands

Canonical build path is the pixi tasks (`docs/development/building_packages.md`);
they are defined in the `rattler-build-env` environment (add `-e rattler-build-env`
if pixi does not select it), use the published channel and `--skip-existing none`:

```bash
pixi run build-native-pkg <recipe> # native recipe (recipes_native/), target platform = host platform
pixi run build-wasm32-pkg <recipe> # build + test for emscripten-wasm32
pixi run build-wasm64-pkg <recipe> # build + test for emscripten-wasm64
pixi run build-wasm-pkg <recipe>   # build + test for both wasm32 and wasm64
```

Prefer the pixi tasks above. If pixi is not available, call `rattler-build` directly and mirror what the tasks do (see `pixi.toml` and `docs/development/building_packages.md`).

Always run the lint check before opening a PR:

```bash
pixi run -e lint-env lint-pkg -- --file recipes/recipes_wasm/<name>/recipe.yaml
```

Docs (in the `documentation-env` environment):

```bash
pixi run -e documentation-env docs-build      # docs-serve / docs-watch also exist
```

## Before you start

- **Check for duplicates.** Look for open PRs against `emscripten-6x` that already touch the package.
- **Check conda-forge for a `noarch` build.** Search conda-forge (e.g. on prefix.dev) for the package first: if it is published there as `noarch`, or otherwise does not require compilation for the target platform, it should be added to / used from conda-forge, not packaged here. If the package is header-only and could potentially be a `noarch` package but conda-forge does not list it as `noarch`, open an issue on the conda-forge feedstock asking for a `noarch` build, and link that issue from the recipe added here (comment in `recipe.yaml`, and mention it in the PR).
- **Check the dependencies.** Every dependency must already exist on 6x (in `recipes_wasm` or on a channel). If one is missing, write or migrate it first. For interdependent stacks, build in dependency order in one worktree (see below).
- **Check the channels.** Merged packages are published to `https://prefix.dev/emscripten-forge/6x` (already wired into the pixi tasks). Use that channel in JupyterLite `environment.yml` files and to check whether a package is live. If a dependency is not published yet, build it locally first in dependency order (see "Build and verify locally").
- **Prefer an upstream release tag** over a commit hash.
  - `${{ version }}` must appear in at least one source url; `emci lint` checks this (`emci/schema.py`), git sources are exempt. `sha256` is mandatory and must be 64 hex chars.
  - Conda versions can't contain `-`. Use e.g. `1.42_20260525` with `url: …${{ version | replace('_','-') }}`.
- Look at similar recipes in `recipes/recipes_wasm` first and follow their conventions.
- The docs examples in `docs/development/adding_packages.md` now use `python-dev` in `host` for pip/meson/rust packages; bare `python` in `host` in older recipes is legacy (see Naming).

## Naming

- Prefer package names that match conda-forge when both ecosystems ship the same project.
- **Static libraries.** A recipe that produces `*.a` names its package `<name>-static` or `lib<name>-static` (follow conda-forge where it exists). The recipe directory keeps the plain name. If a package produces an executable and a static library, split them into multiple outputs (see Multi-output recipes / `libtarski-static` + `tarski`).
- **Pin static libs in `variant.yaml`**, normally on major.minor (`libfoo-static: 1.2`), sometimes on the major only, rarely on the full version. Which granularity applies cannot be answered in general; each package decides on its own. Keep the `-static` pin in sync with the non-static pin when both exist. Recipes should omit version constraints and rely on the global pin (`docs/development/variant_config.md`).
- **Static or shared, never both.** A package produces only `.a` or only `.so`. If the build also emits a `.so`, disable it (`--disable-shared`, `BUILD_SHARED_LIBS=OFF`) or `rm` it.
- If a package tries to produce a `.dylib` when being compiled on a Mac, cross-compilation is not set up properly.
- **Renamed / split packages on 6x:**
  - `python` → `python-dev` in host (headers, static libs); `python` stays in run. Likewise `pyjs-dev` / `pyjs`.
  - `xeus-lite` → `xeus-lite-static`.
  - The compiled Boost parts are `-static` (`boost-random-static`); for header-only Boost, host `boost-headers`.
  - `sentencepiece-static`.

## Recipe anatomy

### Common for all recipes

```yaml
context:
  name: foo
  version: 1.2.3

source:
  url: https://example.org/foo-${{ version }}.tar.gz
  sha256: ...

build:
  number: 0

package:
  name: ${{ name }}
  version: ${{ version }}

requirements:
  build:
  - ${{ compiler('c') }}
  - ${{ compiler('cxx') }}
  - cmake
  - ninja
  host:
  - ...
  run:
  - ...

tests:
- script: generic-testing
  requirements:
    build:
    - generic-testing

about:
  license: MIT
  license_file: LICENSE
  summary: ...
  homepage: ...

extra:
  recipe-maintainers:
  - HumanAuthor
```

- `build.number` is top-level only - `emci lint` rejects it inside outputs.
- `${{ version }}` must appear in at least one source url and `sha256` is mandatory (64 hex chars; `emci/schema.py`).
- Every non-staging output must have a `tests:` section (`emci lint` enforces this).
- `about` is required, including `license` and `license_file`.
- Set `extra.recipe-maintainers` to the GitHub handle(s) of the maintainer(s).
- Increment `build: number` when rebuilding the same version (0 for new/moved recipes).
- `pin_compatible` only works in an output that has the dependency in host. A shared dependency without `run_exports` (e.g. hdf5) gets a plain run dep, not `pin_compatible` - but each shared library itself should declare `run_exports` in its own recipe, so consumers only need the host dep and the correct run dep is added automatically (see `sparrow` / `sparrow-ipc`).
- Do not mix static and shared libraries in one output; split them (`geos` / `geos-static`; see Static libraries / Shared libraries).
- `noarch: python` packages should normally go to conda-forge/staged-recipes unless that is impossible (then follow CFEP-25; see Python recipes).

### Multi-output recipes

Use `outputs:` when one source produces several packages:

- **Executable + static library:** split into multiple outputs (see `libtarski-static` + `tarski` in `recipes/recipes_wasm/tarski`).
- **Interpreter-style recipes:** three outputs (see `perl`):
  - `<name>-data`: runtime data, arch-specific, NOT noarch, no generic-testing.
  - `lib<name>-static`: run dep on the data + `run_exports` `pin_subpackage(<name>-data, exact=True)`.
  - `<name>`: the program, with a run dep on the data.
- **Static + shared split:** separate outputs (see `geos` / `geos-static`, and the static-library skeleton below which has an `outputs:` section).
- `build.number` is top-level in multi-output recipes (same as single-output; `emci lint` rejects `build.number` inside outputs).
- In staging outputs `PKG_VERSION` / `PKG_NAME` are empty; pass them via the script env.
- Outputs can share a build script and parameterize per output (see `libtiff`, which passes `BUILD_SHARED_LIBS` per output).

### Python recipes

#### Compiled extension

```yaml
requirements:
  build:
  - ${{ compiler('c') }}
  - cross-python_${{ target_platform }}
  - python
  - pip              # pip ONLY in build (pip in host breaks crossenv)
  - cython           # build tools here
  host:
  - python-dev
  - numpy
  run:
  - python
  - numpy
tests:
- script: pytester
  files:
    recipe:
    - test_foo.py
  requirements:
    build:
    - pytester
    run:
    - pytester-run
- script: generic-testing
  requirements:
    build:
    - generic-testing
```

The docs show `pytester` and `generic-testing` combined in one script entry; real recipes (`pyb2d3`, `zarr`) split them as above - both patterns exist.

- **build.sh:** `${PYTHON} -m pip install . --prefix="$PREFIX" --no-deps --no-build-isolation -vv` (the docs shorthand is `${PYTHON} -m pip install . ${PIP_ARGS}`).
- **Exclude build leftovers.** Add `files: exclude: ['**/__pycache__/**', '**/*.pyc']` and `python: skip_pyc_compilation: ['**/*.py']` (see `pyb2d3`, `zarr`). Also exclude generated Cython `**/*.c` / `**/*.cpp` (`landlab` shipped ~33 MiB of them).
- **Check pins before assuming a package is unavailable.** Older notes claimed cffi was pinned at 2.0.0 with no 6x build; `variant.yaml` now pins `cffi: 2.1.1` and `recipes/recipes_wasm/cffi` exists. (That recipe hard-codes `cross-python_emscripten-wasm32` and puts `pip` in host - do not copy those two details.)
- **scikit-build-core / CMake:**
  - Add `cmake` + `ninja` to build, otherwise Homebrew's cmake 4.x is used on macOS.
  - Python extension modules are built as side modules: `-DCMAKE_PROJECT_INCLUDE=${RECIPE_DIR}/overwriteProp.cmake` (see `pyb2d3/build.sh`). This is the exception to the "no overwriteProp" rule, which applies to normal C/C++ shared libraries.
  - Point FindPython at the target with `-DPython_EXECUTABLE=${PYTHON} -DPython_INCLUDE_DIR=${PREFIX}/include/python${PY_VER} -DPython_LIBRARY=${PREFIX}/lib/libpython${PY_VER}.a`.
  - nanobind: `-Dnanobind_DIR=$(python -m nanobind --cmake_dir)`.
  - See `pyb2d3`.
- **meson:** use `$MESON_CROSS_PYTHON_FILE` from `cross-python`; do not ship a hand-rolled `emscripten.meson.cross` (see `docs/development/adding_packages.md`, `scikit-image`).
  - OpenMP gets detected on 6x and then needs shared memory. Patch `dependency('OpenMP')` → `dependency('', required: false)` (`scikit-learn`, `fastcan`).
- **maturin / pyo3:** derive the sysconfigdata file from `${target_platform#emscripten-}`.
  - pyo3 too old for py3.14: prefer an upstream version bump. `PYO3_USE_ABI3_FORWARD_COMPATIBILITY=1` is the fallback.
- **setuptools `runtime_library_dirs`** → `--enable-new-dtags` breaks wasm-ld. Patch setup.py with a `target_platform` env check; `sys.platform` is not `emscripten` under crossenv.
- **Python 3.14 (PEP 649):** `self.__annotations__` breaks; use `type(self).__annotations__`.
- **No extension built on Emscripten** (e.g. `SG_PURE_WHEEL`): make the package noarch.
- Rust/PyO3 via maturin usually works out of the box (`rust-nightly` + `maturin` in build); see the rust section of `docs/development/adding_packages.md`.

#### Pure Python (`noarch: python`)

Use `zarr` as the template:

```yaml
context:
  name: zarr
  version: 3.4.2

package:
  name: ${{ name }}
  version: ${{ version }}

build:
  number: 0
  noarch: python
  script: python -m pip install . --no-deps --no-build-isolation --prefix=${PREFIX} -vv
  files:
    exclude:
    - '**/__pycache__/**'
    - '**/*.pyc'
  python:
    skip_pyc_compilation:
    - '**/*.py'

requirements:
  build:
  - python =${{ python_min }}
  - pip
  host:
  - python =${{ python_min }}
  run:
  - python >=${{ python_min }}

tests:
- script: target_platform=${{ host_platform }} generic-testing
  requirements:
    build:
    - generic-testing
```

- no cross-python, no compiler;
- build: `python =${{ python_min }}` + pip (+ build backend); host: `python =${{ python_min }}`; run: `python >=${{ python_min }}`
- script: `python -m pip install . --no-deps --no-build-isolation --prefix=${PREFIX} -vv` (install with the native build Python; cross-python cannot be activated for `target_platform=noarch`)
- test: `script: target_platform=${{ host_platform }} generic-testing` (generic-testing asserts on `target_platform=noarch`; header-only `noarch: generic` recipes do the same, e.g. `eigen`).

`noarch: python` packages should normally go to conda-forge/staged-recipes instead; only add them here when that is impossible, then follow CFEP-25 (`docs/development/adding_packages.md`).

### R recipes

For a package without other R dependencies:

```yaml
context:
  name: mypkg
  version: 1.0.0

package:
  name: r-${{ name }}
  version: ${{ version }}

source:
  url:
  - https://cran.r-project.org/src/contrib/${{ name }}_${{ version }}.tar.gz
  - https://cloud.r-project.org/src/contrib/${{ name }}_${{ version }}.tar.gz
  - https://cran.r-project.org/src/contrib/Archive/${{ name }}/${{ name }}_${{ version }}.tar.gz

build:
  number: 0
  script: $R CMD INSTALL $R_ARGS .

requirements:
  build:
  - cross-r-base ==${{ r_base }}
  - ${{ compiler('c') }}
  host:
  - r-base ==${{ r_base }}

tests:
- package_contents:
    lib:
    - R/library/${{ name }}/libs/${{ name }}.so
- script:
  - run_r_test test_${{ name }}.R
  - generic-testing
  files:
    recipe:
    - test_${{ name }}.R
  requirements:
    build:
    - r-wasm-tester
    - generic-testing
```

- Provide multiple source URLs; the CRAN mirrors are often flaky.
- R dependencies such as [Rcpp](https://cran.r-project.org/web/packages/Rcpp/index.html) must appear in `build`, `host`, and `run`:

```yaml
requirements:
  build:
  - cross-r-base ==${{ r_base }}
  - ${{ compiler('c') }}
  - ${{ compiler('cxx') }}
  - r-rcpp
  host:
  - r-base ==${{ r_base }}
  - r-rcpp
  run:
  - r-rcpp
```

- Tests typically check package contents and run a script via `r-wasm-tester`, plus `generic-testing`.
- Example recipes: `r-yaml`, `r-plyr`.

### Octave recipes

Octave packages are named `octave-<pkg>`.

```yaml
context:
  name: image
  version: 2.20.1

package:
  name: octave-${{ name }}
  version: ${{ version }}

source:
  url: https://example.org/image-${{ version }}.tar.gz
  sha256: ...

build:
  number: 0
  script: build.sh

requirements:
  build:
  - ${{ compiler('c') }}
  - make
  host:
  - octave

tests:
- package_contents:
    files:
    - share/octave/packages/${{ name }}-${{ version }}/imgetfile.m
- script:
  - node "$PREFIX/bin/octave-cli" "./image.m"
  - generic-testing
  files:
    recipe:
    - image.m
  requirements:
    build:
    - nodejs
    - generic-testing
```

- Build with the packaged `mkoctfile` and install into `$PREFIX/share/octave/packages/` (see Build scripts for the env setup).
- Example recipes: `octave-image`, `octave-datatypes`.

### Fortran recipes

Packages that need the Flang runtime should depend on `libflang-rt-static` (and pin it with `pin_compatible` when it is a run dependency). See `slicot`.

```yaml
requirements:
  build:
  - ${{ compiler('fortran') }}
  - ${{ compiler('c') }}
  host:
  - libflang-rt-static
  run:
  - ${{ pin_compatible('libflang-rt-static', lower_bound='x.x', upper_bound='x.x') }}
```

### Shared libraries

Shared libraries are rarer; `sparrow` and `xeus` are examples.

```yaml
context:
  name: libfoo
  version: 1.2.3

package:
  name: ${{ name }}
  version: ${{ version }}

source:
  url: https://example.org/foo-${{ version }}.tar.gz
  sha256: ...

build:
  number: 0
  script: build.sh

requirements:
  build:
  - ${{ compiler('c') }}
  - ${{ compiler('cxx') }}
  - cmake
  - ninja
  host:
  - ...
  run_exports:
  - ${{ pin_subpackage('libfoo', upper_bound='x.x') }}

tests:
- package_contents:
    lib:
    - lib/libfoo.so
```

- Keep the plain package name.
- Add `run_exports` `pin_subpackage(<name>, upper_bound='x.x')`.
- Pass `${CMAKE_ARGS}`, so there is no versioned soname; generic-testing rejects versioned and symlinked `.so` files (`recipes/recipes_native/generic-testing/generic_testing/check_lib.py`).
- Custom `CMAKE_SHARED_LINKER_FLAGS` must include `${LDFLAGS}`. It carries `-Wl,-rpath,/lib`; without it, the browser loader 404s on dependent `.so` files.
- A C test program that links a C++ `.so` needs `LINKER_LANGUAGE CXX`.

### Static libraries

```yaml
context:
  name: libfoo
  version: 1.2.3

source:
  url: https://example.org/foo-${{ version }}.tar.gz
  sha256: ...

build:
  number: 0

outputs:
- package:
    name: libfoo-static
    version: ${{ version }}
  requirements:
    build:
    - ${{ compiler('c') }}
    - ${{ compiler('cxx') }}
    - cmake
    - ninja
    host:
    - libbar-static
    run:
    # a static lib depending on other static libs: pin them in run
    - ${{ pin_compatible('libbar-static', lower_bound='x.x', upper_bound='x.x') }}
  build:
    script: build.sh
  tests:
  - package_contents:
      lib:
      - libfoo.a
      include:
      - foo.h
  - script: generic-testing
    requirements:
      build:
      - generic-testing

about:
  license: MIT
  license_file: LICENSE
  summary: ...
  homepage: ...

extra:
  recipe-maintainers:
  - HumanAuthor
```

- Always pin `sha256`, names end in `-static`, and run deps use `pin_compatible` (see Naming).
- See Build scripts for the CMake `build.sh` and configure/make commands.

## Build scripts

### CMake

`build.sh` (see `libtiff`, which parameterizes `BUILD_SHARED_LIBS` per output):

```bash
#!/bin/bash
set -e
mkdir _build && cd _build
emcmake cmake .. -GNinja ${CMAKE_ARGS} \
  -DCMAKE_INSTALL_PREFIX=$PREFIX -DCMAKE_PREFIX_PATH=$PREFIX -DCMAKE_INSTALL_LIBDIR=lib \
  -DBUILD_SHARED_LIBS=OFF -DCMAKE_POSITION_INDEPENDENT_CODE=ON
ninja install
```

- For CMake generally: use `emcmake`/`emmake` and pass `${CMAKE_ARGS}` (see `docs/development/adding_packages.md`). For normal shared libraries, do **not** use `overwriteProp.cmake` or hard-code `-sSIDE_MODULE=1` / `-sWASM_BIGINT`; on 6x, `-shared` / `BUILD_SHARED_LIBS=ON` produces real shared libraries. (Python extension side modules are the exception - see Python recipes.)

### Configure / Make

`emconfigure ./configure --host=${HOST} --prefix=$PREFIX --disable-shared`.

- Always pass `--disable-shared` for `-static` recipes. On macOS libtool makes only the `.a`, but on Linux CI it also builds a `.so`, so local green ≠ CI green.
- Without `--host`, configure detects darwin on macOS.

### Language build scripts

- **Python extension:** `${PYTHON} -m pip install . --prefix="$PREFIX" --no-deps --no-build-isolation -vv` (the docs shorthand is `${PYTHON} -m pip install . ${PIP_ARGS}`).
- **Pure Python:** `python -m pip install . --no-deps --no-build-isolation --prefix=${PREFIX} -vv` (native build Python; cross-python cannot be activated for `target_platform=noarch`).
- **R:** `build: script: $R CMD INSTALL $R_ARGS .`.
- **Octave:** use the packaged `mkoctfile` and install into `$PREFIX/share/octave/packages/`:

  ```bash
  export OCTAVE_HOME="$PREFIX"
  export MKOCTFILE="$PREFIX/bin/$HOST-mkoctfile"
  export CC=emcc
  export CXX=em++

  PKG_DIR="$PREFIX/share/octave/packages/image-${PKG_VERSION}"
  # copy DESCRIPTION / COPYING / INDEX / .m sources, then build and install .oct files
  ```

- **Fortran:** pass `${FINTRINSIC_MODS}` and use `command cmake --build/--install` (see Troubleshooting).

### wasm32 and wasm64: never hard-code the arch

- **`target_platform`:** use `${{ target_platform }}`, never `emscripten-wasm32`. That includes `cross-python_${{ target_platform }}`.
- **Host triple:** use `${HOST}`, never `--host=wasm32-unknown-emscripten`.
- **Arch-specific values** go in a branch in build.sh:

  ```bash
  if [ "$target_platform" == "emscripten-wasm32" ]; then export SOMETHING=32
  elif [ "$target_platform" == "emscripten-wasm64" ]; then export SOMETHING=64; fi
  ```

- **Build both arches.** Things break on wasm64 only:
  - openssl's Configure `gcc` uses a 32-bit BN_ULONG;
  - ctypes bindings without `argtypes` / with `restype` typos fail when C long / pointers are passed (and a Python 0 for NULL too), so declare prototypes;
  - Fortran hidden strlen is int vs size_t;
  - a setup.py that runs plain cmake needs `CMAKE_SIZEOF_VOID_P 8` (`qdldl`). generic-testing also checks `*ConfigVersion.cmake` files for the correct pointer size per arch.
- Both arches are built by default (CI's wasm matrix is `emscripten-wasm32` + `emscripten-wasm64`).
  wasm32-only (or wasm64-only) is allowed only in very rare cases, and any PR doing it must say so prominently and elaborate why the other arch is not possible:

  ```yaml
  extra:
    ci:
      platforms:
        emscripten-wasm32: true
        emscripten-wasm64: false
  ```

### Threading: off

- **No threads.** Recipes are built without threads. generic-testing scans `.a`/`.so` files for pthread symbols and fails (`check_lib.py`, `check_no_pthread_symbols`).
- **Why old recipes break:** 4x needed threads explicitly; on 6x they're fully supported, so builds that enable them by default now fail.
- **Turn them off** with the project's own switch first (`-DFOO_THREADS=OFF`, `-DNANOFLANN_NO_THREADS`, duckdb `DISABLE_THREADS=ON`, GDAL `GDAL_USE_CPL_MULTIPROC_PTHREAD=OFF`). Otherwise try `-sUSE_PTHREADS=0`.
  - An unconditional `-pthread` adds the `+atomics` target feature without pthread symbols; generic-testing misses it (it only checks symbols), so check the target_features yourself.
- **`generic-testing --allow-pthread`** is acceptable only for:
  - ABI stubs (abseil mutex / TLS keys, libxml2, Rust staticlibs bundling std::thread) - see also `docs/development/migrating_4x_to_6x.md` (`lxml`);
  - code where threads start only on request (default 1 thread) and nothing compiles with `-pthread`.
  - Always explain it in a recipe comment and in the PR.
- **Real std::thread with no off switch:** patch it to run inline (leveldb compaction, cohomcalg). Otherwise leave the recipe for a maintainer to decide.
- If a package really needs threading, be careful: mixing unthreaded and threaded packages may not work.

### Patches

- Generate them with `git diff`. rattler-build rejects malformed hunks.
- rattler-build silently SKIPS a hunk whose result text already appears nearby. When the fixed line duplicates a neighbour, use `git diff -U10`.
- Comment each patch in recipe.yaml with what it does and why. Mention when it's taken from Pyodide.
- A changed upstream tarball: update the sha256 after re-downloading and verifying it.

## Testing

- Every non-staging output must have a `tests:` section (`emci lint` enforces this). Include `generic-testing` in addition to package-specific tests.
- **Static libs:** `package_contents` (lib + include) + `generic-testing`.
- **Programs:** `package_contents` `bin:` globs append `.js` / `.wasm`, so list wasm CLI outputs under `files:`. Tests calling `node` must list `nodejs` in the test requirements.
- **Python:** `pytester`, with test files in the recipe dir, plus `generic-testing`.
  - pytester ships only `test_*.py` into the wasm FS. Data files go via a host-side generator that writes a base64 `test_<x>.py` module.
  - Keep existing upstream / recipe tests. A playwright test uses conda-forge `playwright` + `playwright-python` (see the `playwright` pin in `variant.yaml`).
- **R:** `package_contents` + `run_r_test` via `r-wasm-tester` + `generic-testing` (see R recipes).
- **Octave:** `package_contents` + `node "$PREFIX/bin/octave-cli" ./<test>.m` + `generic-testing` (see Octave recipes).
- **What generic-testing checks** (`recipes/recipes_native/generic-testing/generic_testing/`): file architecture/address size, no pthread symbols unless `--allow-pthread`, no symlinked/versioned `.so`, and `*ConfigVersion.cmake` pointer-size checks.

## Build and verify locally

```bash
pixi run -e rattler-build-env build-wasm-pkg recipes/recipes_wasm/<name>   # both arches
pixi run -e lint-env lint-pkg -- --file recipes/recipes_wasm/<name>/recipe.yaml   # ALWAYS before a PR
```

- **Tools:** rattler-build must be on PATH (the `rattler-build-env` pixi env here; older notes mention an `emf` micromamba env). The `lint-pkg` pixi task above runs `emci lint` in its own `lint-env` environment (with pyyaml/pydantic/…); `ci_env.yml` is the equivalent micromamba env still used by CI.
- **Both arches must pass.** Only submit recipes that built and passed their tests for wasm32 AND wasm64.
- **Stale packages:**
  - A test-only change keeps the package hash. The pixi tasks pass `--skip-existing none`, so the recipe itself is always rebuilt - but delete the old `.conda` from `output/` before re-verifying if you suspect a stale test result (e.g. for locally rebuilt dependencies).
  - Failed-test packages can stay in `output/` and get skipped next time.
  - Rebuilding a dependency with the same build string makes consumers reuse a cached stale copy. For local iteration, build the dependency with `--build-num N` (an unused N; the recipe stays 0).
- **One build at a time:**
  - Never start two builds of the same recipe at once; same-second starts share a work dir.
  - Kill an old wasm32→wasm64 loop before restarting in the same worktree.
- **Interdependent stacks:** build in ONE worktree, in dependency order, without wiping `output/` (the local channel feeds later builds).
  - CI sorts a PR's recipes by the outputs' requirements. A dependency only in a staging cache's host is invisible, so also list it in the output's host.
- **Python builds:** pytester downloads a browser per env; run them in batches of ≤ 7.
- **Disk:** builds fill it fast.
  - Reuse one or two worktrees (inside the repo, `_scratch/`, which is not currently in `.gitignore` - never commit it).
  - After a build, delete `output/bld`, `output/src_cache`, `output/build_cache` (10+ GB possible).
  - Check `df -h` before big builds.
- **Can't verify on macOS:** R packages, rustup-based recipes, and some scikit-build-core / nanobind builds that pick the macOS python. Say so in the PR.

## Troubleshooting

### Common 6x breakages

Operational experience not yet collected in `docs/development/troubleshooting.md` (whose build-time section is still empty):

- **CMake:** an old `cmake_minimum_required` (<3.5) needs `-DCMAKE_POLICY_VERSION_MINIMUM=3.5`. Use `cmake --compile-no-warning-as-error` against `-Werror` on clang-23 deprecations.
- **clang:** newer clang makes `-Wincompatible-pointer-types` an error.
- **emscripten 6 removals:**
  - `getdtablesize()` is gone;
  - `.html` output is broken (emit `.js`).
- **`EMCC_CFLAGS`:** the activation scripts export `EMCC_CFLAGS=…` (see `recipes/recipes_native/emscripten-core/activate.sh`), and emcc appends it to every call, so `-O` flags from setup.py / CMake never apply. For size use `export EMCC_CFLAGS="${EMCC_CFLAGS/-O2/-Oz}"`.
- **flang (`compiler('fortran')`):**
  - pass `${FINTRINSIC_MODS}` (exported by `recipes/recipes_native/flang_emscripten-wasm/activate.sh`);
  - use `command cmake --build/--install`, because the activation's cmake function adds toolchain args;
  - COMMON blocks are unsupported ("common symbols are not yet implemented for Wasm").
- **protoc** in build must match `libprotobuf-static` (check the current pins in `variant.yaml`).
- **Thin LTO bitcode archives** fail generic-testing; patch out a forced `-flto`.
- Runtime `PyLong_FromLongLong` import errors: see `docs/development/troubleshooting.md` (don't mix 4x/6x channel generations; `-sWASM_BIGINT` normally comes from the toolchain/`cross-python`).

### macOS-local gotchas (wasm CI is Linux)

Wasm recipes are built on `ubuntu-latest` for both arches (`.github/workflows/build_recipes_ubuntu.yaml`); the macOS workflow covers `recipes_native` only. So macOS-only failures are local-environment artifacts - but they mask real Linux failures:

- **`sed -i`:** BSD `sed -i` in build scripts fails. Prefer patch files, or `sed -i.bak … && rm *.bak`, or add conda-forge `sed` to build.
- **Case-insensitive FS:** `build/` vs Bazel `BUILD`; `bin/Singular` vs `bin/singular`; perl's `makefile` vs `Makefile`.
- **Host tools:**
  - Bare `ranlib` corrupts emar archives ("section too large"). Pass `RANLIB=emranlib`, or use a PATH shim script `exec emranlib "$@"` (a symlink breaks it).
  - Recipes that honor `$AR` / `$RANLIB` should `export AR=emar RANLIB=emranlib`. The user's shell may leak a darwin ranlib.
  - Makefiles keyed on `uname -s` take Darwin paths, so force `UNAME_S`.
  - Host Makefiles may emit `.dylib`s (see Naming).
- **Shell pitfalls:**
  - Multi-line `VAR=… \` env prefixes followed by a blank line silently drop the vars.
  - Test scripts using `dirname "$0"` point at conda_build.sh; use `$PWD`.

## Branches and PRs

- **Branch:** `migrate-6x/<name>`, or `migrate-6x/<group>` for related recipes. A plain `migrate/` prefix is taken. Force-push and remote branch deletion may be blocked; push to a new branch name instead.
- **PR target:** `emscripten-forge/recipes`, branch `emscripten-6x`.
  - Compute unmigrated lists from `upstream/emscripten-6x`; the local branch may be stale.
- **Scope (recipe PRs):**
  - One package, or a handful of related ones, per PR. No cap on the number of PRs.
  - Only recipes and `variant.yaml` may change.
  - The build number is 0 for new / moved recipes; increment `build: number` when rebuilding the same version.
- **Don't modify** recipes already in `recipes_wasm` unless that is the task or absolutely needed (e.g. a bug in a pre-existing recipe). In that case it **must be mentioned** in the PR.
- **Migration:** if building a recipe that existed in 4x but is not yet migrated, move it from `recipes_emscripten/<name>` to `recipes_wasm/<name>`, deleting the old dir. Make the dependencies work first. See `docs/development/migrating_4x_to_6x.md` for the checklist.

- **PR body:**
  - Start with a clear disclosure that the PR was generated/written by an AI agent (name the tool), and any "Waiting for #…" callout.
  - Then an **About** section: what the package does, why it's cool on emscripten-forge, links (homepage, repo, docs), and ideally why it's nice in JupyterLite.
  - Optionally an inline image, only if one already exists (the upstream README via `https://github.com/<org>/<repo>/raw/HEAD/<path>`, or docs `_images/`, checked with curl).
  - The **package size** per arch: download (.conda) and installed size. If the package size is big (≥10MB) mention that, and consider compiler flags to reduce the size, or check that no unneeded files are included.
  - Which recipes moved and what changed for 6x. Flag anything unusual (`--allow-pthread`, wasm32-only, skipped tests).
- **Showcase focus:** new packages with rich notebook output (matplotlib, SVG, `_repr_*_`) are welcome.

## Working in this repo (tool hygiene)

- Some agent harnesses reject shell expansions in tool calls. Prefer one plain command per tool call: no `$VAR`, `~`, `$(…)`, `for`, `cd … &&`, `;`, or `sed -i` on the command line; use absolute paths (with `git -C <dir>` for git).
  - Put anything with logic into a script under `_scratch/` and run `bash _scratch/x.sh args`.
- **Files:** edit them with the file read/edit/write tools, not shell one-liners (no `python -c`, `sed -i`, etc.). Don't read outside the repo (e.g. `/private/tmp` task output); have scripts write logs under `_scratch/logs/` and read those.

## Recipe conventions (summary)

- Add new wasm recipes under `recipes/recipes_wasm/<name>/`; update an existing recipe instead of duplicating it.
- Always pin `sha256` on sources (`${{ version }}` in the url - lint checks both).
- Both `emscripten-wasm32` and `emscripten-wasm64` are built by default; override `extra.ci.platforms` only when a package cannot support one, and justify it in the PR.
- Do not mix static and shared libraries in one output; split them (`geos` / `geos-static`). Shared libraries need `run_exports`; static packages end in `*-static` and consumers pin them with `pin_compatible` (see `docs/development/migrating_4x_to_6x.md`).
- Include `generic-testing` in addition to package-specific tests.
- `noarch: python` packages should go to conda-forge/staged-recipes unless that is impossible (then follow CFEP-25).
- Increment `build: number` when rebuilding the same version (0 for new/moved recipes).
- Set `extra.recipe-maintainers` to the GitHub handle(s) of the maintainer(s).

## Boundaries

- Git is read-only unless explicitly asked: do not commit, stage, push, branch, or rewrite history on your own. (The branch/PR conventions above describe what the human does with the finished work.)
- Do not commit build output or generated files: `output/`, `_output*/`, `.pixi/`, `pixi.lock`, `__pycache__/`, `docs/_build/`, `_scratch/`.
- Do not hand-edit `pixi.lock`; change `pixi.toml` and re-lock.
- Ask before adding dependencies or modifying shared toolchain recipes under `recipes/recipes_native/`.
- Never hardcode secrets or credentials.

## Where to learn more

- `docs/development/adding_packages.md` - recipe structure per ecosystem (C/C++, Python, R, Octave, Fortran)
- `docs/development/building_packages.md` - building with pixi / rattler-build
- `docs/development/variant_config.md` - variants and global pins (note: its `r_base` example with 4.5.3/4.6.1 is stale - `variant.yaml` currently pins only `4.6.2`)
- `docs/development/troubleshooting.md` - known runtime errors (its build-time section is still empty; see Troubleshooting above)
- `docs/development/migrating_4x_to_6x.md` - 4x -> 6x migration checklist and reference recipes
- `emci/README.md` - local testing of lint / sync tooling
- `recipes/recipes_native/generic-testing/generic_testing/` - what generic-testing actually checks
- `variant.yaml` - current pins and compiler versions
