# Adding packages

To add a new package to emscripten-forge, open a Pull Request in the [recipes repository](https://github.com/emscripten-forge/recipes/pulls).
The recipe format is described in the [rattler-build recipe file reference](https://rattler-build.prefix.dev/latest/reference/recipe_file/).

New packages target the **6x** channel ([`emscripten-forge/6x`](https://prefix.dev/channels/@emscripten-forge/6x)) and should follow the conventions below. If you are updating an existing 4x recipe, see also {doc}`migrating_4x_to_6x`.

## Where to put recipes

- `recipes/recipes_wasm/`: packages for `emscripten-wasm32` and `emscripten-wasm64`
- `recipes/recipes_native/`: native tooling used during builds (compilers, `cross-python`, testers, etc.)

Put new wasm packages under `recipes/recipes_wasm/<name>/`. Do not add new recipes under the legacy `recipes/recipes_emscripten/` directory.

## Conventions for all packages

- Prefer package names that match [conda-forge](https://conda-forge.org/) when both ecosystems ship the same project.
- Do not mix static and shared libraries in the same package output. Split them into separate outputs (for example `geos` / `geos-static`).
- Shared libraries need `run_exports`.
- Static library packages should end with `*-static`. Consumers should use `pin_compatible`, and new pins belong in the `variant.yaml` file.
- Include `generic-testing` in addition to package-specific tests:

```yaml
tests:
- script: generic-testing
  requirements:
    build:
    - generic-testing
```

- Both `emscripten-wasm32` and `emscripten-wasm64` are built by default. Override `extra.ci.platforms` only when a package cannot support one of them:

```yaml
extra:
  ci:
    platforms:
      emscripten-wasm32: true
      emscripten-wasm64: false
```

- The [emscripten-forge-bot](https://github.com/emscripten-forge-bot) runs daily version updates when new upstream releases are available. Skip those automatic updates with:

```yaml
extra:
  skip-auto-updates: true
```

## C/C++ packages

### CMake

Use `emcmake` / `emmake` and pass `${CMAKE_ARGS}` so the toolchain picks up the cross-compilation settings:

```bash
emcmake cmake ${CMAKE_ARGS} -S . -B build \
    -DCMAKE_BUILD_TYPE=Release \
    -DBUILD_SHARED_LIBS=ON

emmake cmake --build build --target install -j${CPU_COUNT}
```

For normal shared libraries, do **not** use `overwriteProp.cmake` or hard-code `-sSIDE_MODULE=1` / `-sWASM_BIGINT`. On 6x, `-shared` / `BUILD_SHARED_LIBS=ON` produces real shared libraries.

Example recipes:

* [geos](https://github.com/emscripten-forge/recipes/tree/emscripten-6x/recipes/recipes_wasm/geos) (shared + static outputs)
* [xeus](https://github.com/emscripten-forge/recipes/tree/emscripten-6x/recipes/recipes_wasm/xeus)

### Configure / Make

Replace `./configure` with `emconfigure ./configure` (see the [emscripten documentation](https://emscripten.org/docs/compiling/Building-Projects.html#integrating-with-a-build-system)).

## Python packages

### pip / setuptools

For a simple extension module, requirements usually look like:

```yaml
requirements:
  build:
  - python
  - cross-python_${{ target_platform }}
  - ${{ compiler("c") }}
  - pip
  host:
  - python-dev
  run:
  - python
```

Build with:

```bash
${PYTHON} -m pip install . ${PIP_ARGS}
```

Add `pytester` and `generic-testing` for tests:

```yaml
tests:
- script:
  - pytester
  - generic-testing
  requirements:
    build:
    - pytester
    - generic-testing
    run:
    - pytester-run
  files:
    recipe:
    - test_bitarray.py
```

Example recipes:

* [bitarray](https://github.com/emscripten-forge/recipes/tree/emscripten-6x/recipes/recipes_wasm/bitarray)

### meson

Meson packages should use the cross file provided by `cross-python` via `$MESON_CROSS_PYTHON_FILE`. Do not ship a hand-rolled `emscripten.meson.cross` in the recipe.

```yaml
requirements:
  build:
  - ${{ compiler('cxx') }}
  - cross-python_${{ target_platform }}
  - meson-python
  - pip
  host:
  - python-dev
```

```bash
${PYTHON} -m pip install . ${PIP_ARGS} \
    -Csetup-args="--cross-file=$MESON_CROSS_PYTHON_FILE"
```

Example recipes:

* [contourpy](https://github.com/emscripten-forge/recipes/tree/emscripten-6x/recipes/recipes_wasm/contourpy)
* [numpy](https://github.com/emscripten-forge/recipes/tree/emscripten-6x/recipes/recipes_wasm/numpy)

### rust

Building Rust packages with PyO3 / maturin typically works out of the box. Prefer `rust-nightly` and `maturin`:

```yaml
requirements:
  build:
  - cross-python_${{ target_platform }}
  - rust-nightly
  - maturin
  host:
  - python-dev
```

Some packages also need `cffi` and/or `setuptools-rust`. Build with `${PYTHON} -m pip install . ${PIP_ARGS}` (or the package-specific maturin/pip invocation used by similar recipes).

Example recipes:

* [pydantic-core](https://github.com/emscripten-forge/recipes/tree/emscripten-6x/recipes/recipes_wasm/pydantic-core)
* [cryptography](https://github.com/emscripten-forge/recipes/tree/emscripten-6x/recipes/recipes_wasm/cryptography)
* [pycrdt](https://github.com/emscripten-forge/recipes/tree/emscripten-6x/recipes/recipes_wasm/pycrdt)

### `noarch: python`

`noarch: python` packages should normally be submitted to [conda-forge/staged-recipes](https://github.com/conda-forge/staged-recipes). Prefer that path whenever possible.

If packaging on conda-forge is not possible for some reason, add the recipe here and follow [CFEP-25](https://github.com/conda-forge/cfep/blob/main/cfep-25.md):

```yaml
requirements:
  build:
  - python =${{ python_min }}
  host:
  - python =${{ python_min }}
  run:
  - python >=${{ python_min }}
```

Install with the native build Python (cross-python cannot be activated for `target_platform=noarch`), and run generic testing with `target_platform=${{ host_platform }} generic-testing`. See [zarr](https://github.com/emscripten-forge/recipes/tree/emscripten-6x/recipes/recipes_wasm/zarr).

## R packages

For a package without other R dependencies:

```yaml
build:
  script: $R CMD INSTALL $R_ARGS .

requirements:
  build:
  - cross-r-base ==${{ r_base }}
  - ${{ compiler("c") }}
  host:
  - r-base ==${{ r_base }}
```

Provide multiple source URLs, the CRAN mirrors are often flaky:

```yaml
source:
  url:
  - https://cran.r-project.org/src/contrib/${{ name }}_${{ version }}.tar.gz
  - https://cloud.r-project.org/src/contrib/${{ name }}_${{ version }}.tar.gz
  - https://cran.r-project.org/src/contrib/Archive/${{ name }}/${{ name }}_${{ version }}.tar.gz
```

R dependencies such as [Rcpp](https://cran.r-project.org/web/packages/Rcpp/index.html) must appear in `build`, `host`, and `run`:

```yaml
requirements:
  build:
  - cross-r-base ==${{ r_base }}
  - ${{ compiler("c") }}
  - ${{ compiler("cxx") }}
  - r-rcpp
  host:
  - r-base ==${{ r_base }}
  - r-rcpp
  run:
  - r-rcpp
```

Tests typically check package contents and run a script via `r-wasm-tester`, plus `generic-testing`:

```yaml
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

Example recipes:

* [r-yaml](https://github.com/emscripten-forge/recipes/tree/emscripten-6x/recipes/recipes_wasm/r-yaml)
* [r-plyr](https://github.com/emscripten-forge/recipes/tree/emscripten-6x/recipes/recipes_wasm/r-plyr)

## Octave packages

Octave packages are named `octave-<pkg>`.

```yaml
context:
  name: image
  version: 2.20.1

package:
  name: octave-${{ name }}
  version: ${{ version }}

requirements:
  build:
  - ${{ compiler('c') }}
  - make
  host:
  - octave
```

Build with the packaged `mkoctfile` and install into `$PREFIX/share/octave/packages/`:

```bash
export OCTAVE_HOME="$PREFIX"
export MKOCTFILE="$PREFIX/bin/$HOST-mkoctfile"
export CC=emcc
export CXX=em++

PKG_DIR="$PREFIX/share/octave/packages/image-${PKG_VERSION}"
# copy DESCRIPTION / COPYING / INDEX / .m sources, then build and install .oct files
```

For testing, run a `.m` script with `octave-cli` and include `generic-testing`:

```yaml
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

Example recipes:

* [octave-image](https://github.com/emscripten-forge/recipes/tree/emscripten-6x/recipes/recipes_wasm/octave-image)
* [octave-datatypes](https://github.com/emscripten-forge/recipes/tree/emscripten-6x/recipes/recipes_wasm/octave-datatypes)

## Fortran

Packages that need the Flang runtime should depend on `libflang-rt-static` (and pin it with `pin_compatible` when it is a run dependency). See [slicot](https://github.com/emscripten-forge/recipes/tree/emscripten-6x/recipes/recipes_wasm/slicot).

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

## Zig

Zig cross-compiles to `wasm32-emscripten` and `wasm64-emscripten`, but it ships neither Emscripten's libc nor a linker for Emscripten modules. A Zig recipe therefore builds a static archive with `zig build` and, if it needs a shared library or an executable, links it with `emcc`.

`${{ compiler('zig') }}` installs the Zig compiler with the matching Emscripten toolchain (`zig_emscripten-wasm32` / `zig_emscripten-wasm64`) and exports:

- `ZIG_TARGET`: `wasm32-emscripten` or `wasm64-emscripten`.
- `ZIG_ARGS`: arguments for `zig build`: `-Dtarget=$ZIG_TARGET`, `--search-prefix $PREFIX` and `--search-prefix` on Emscripten's sysroot, which provides the libc headers for C sources. `-Dtarget` requires the project's `build.zig` to use `b.standardTargetOptions()`.

```yaml
requirements:
  build:
  - ${{ compiler('c') }}  # pins Emscripten to the version of variant.yaml, compiler('zig') does not
  - ${{ compiler('zig') }}
  - zig 0.17.0.*  # only if the project needs a specific Zig release
```

```bash
export ZIG_GLOBAL_CACHE_DIR="$SRC_DIR/zig-global-cache"

zig build ${ZIG_ARGS} --prefix "$PREFIX" -Doptimize=ReleaseSmall

# Shared library: let emcc turn the archive into a side module.
emcc ${CFLAGS} -O2 -shared \
    -Wl,--whole-archive "$PREFIX/lib/libpackage.a" -Wl,--no-whole-archive \
    -o "$PREFIX/lib/libpackage.so"
```

Zig code is position independent on Emscripten targets, so the archive can be linked into side modules as is. Things to keep in mind:

- Emscripten owns the linear memory. Zig's default `std.heap.page_allocator` calls `memory.grow` behind its back, so use `std.heap.c_allocator` (with `link_libc = true`) or override `os.heap.page_allocator` in the root source file, as the patch of [libghostty-vt](https://github.com/emscripten-forge/recipes/tree/emscripten-6x/recipes/recipes_wasm/libghostty-vt) does.
- Zig cannot link executables for Emscripten and `pub fn main` is not exported from an archive: export the entry point from C-ABI code (`export fn main(argc: c_int, argv: [*][*:0]u8) c_int`) and link the archive with `emcc`.
- The search prefixes of `ZIG_ARGS` apply to every artifact of the build, native helper tools included: a native C tool built by the same `zig build` can pick up Emscripten's headers.

Test the library from C with `emcc` and `node`, as in the [libghostty-vt](https://github.com/emscripten-forge/recipes/tree/emscripten-6x/recipes/recipes_wasm/libghostty-vt) tests, and include `generic-testing`.

Example recipes:

* [libghostty-vt](https://github.com/emscripten-forge/recipes/tree/emscripten-6x/recipes/recipes_wasm/libghostty-vt) (static + shared outputs)
