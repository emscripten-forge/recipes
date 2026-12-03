```{post} 2024-05-10
:author: derthorsten
:category: rust
```

# Local builds with `pixi`

Setting up a local build environment for emscripten-forge used to be a very complicated process with many dependencies and many steps.
But with the usage  of [pixi](https://pixi.sh/latest/) this has become trivial!

```bash
# this only needs to be done once
pixi run setup

# thats it! packages can now be built
pixi run build-emscripten-wasm32-pkg recipes/recipes_emscripten/regex
```

````{important}
On the **6x** branch, wasm recipes live under `recipes/recipes_wasm/` (formerly `recipes/recipes_emscripten/`).
See the [4x to 6x migration guide](../../development/migrating_4x_to_6x.md) for the directory rename and other recipe updates.
````
