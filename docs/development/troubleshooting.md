# Troubleshooting

Building for `emscripten-wasm32` and `emscripten-wasm64` is a complex task. This section collects tips for common issues.

## Build-time errors

This section is still empty. Contributions are welcome via pull request.

## Runtime errors

### `PyLong_FromLongLong`: imported function does not match the expected type

When importing a shared library or Python package at runtime, the following error may appear:

```
LinkError: WebAssembly.instantiate():
   function="PyLong_FromLongLong":
   imported function does not match the expected type
```

or another message mentioning `*LongLong`.

On current 6x builds, `-sWASM_BIGINT` is normally provided by the toolchain and `cross-python`. If this error still appears:

- Confirm packages come from the same channel generation (do not mix `emscripten-forge/4x` and `emscripten-forge/6x`).
- Confirm the extension was built against the same Python version that loads it.
- Check that custom `LDFLAGS` / build scripts are not stripping `-sWASM_BIGINT` from the link line.
