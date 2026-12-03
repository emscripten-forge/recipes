import os
from pathlib import Path

THIS_DIR = os.path.dirname(os.path.realpath(__file__))
REPO_ROOT = Path(THIS_DIR).parents[0].resolve()
RECIPES_ROOT = REPO_ROOT / "recipes"
# On 6x, migrated wasm recipes live in recipes_wasm.
RECIPES_EMSCRIPTEN_DIR = RECIPES_ROOT / "recipes_wasm"
RECIPES_WASM_DIR = RECIPES_ROOT / "recipes_wasm"
# Unmigrated recipes still under the old 4x-style path.
TO_MIGRATE_RECIPES_EMSCRIPTEN_DIR = RECIPES_ROOT / "recipes_emscripten"

# rattler build related
RATTLER_CONDA_BUILD_CONFIG_PATH = os.path.join(REPO_ROOT, "variant.yaml")

CONDA_PREFIX = os.environ.get("CONDA_PREFIX")
if CONDA_PREFIX is None:
    raise RuntimeError(
        "environment variable `CONDA_PREFIX` is not set but needed to run this script"
    )
CONDA_BLD_DIR = os.path.join(CONDA_PREFIX, "conda-bld")
Path(CONDA_BLD_DIR).mkdir(exist_ok=True)

DEFAULT_EMSCRIPTEN_FORGE_CHANNEL = "emscripten-forge/6x"

PKG_EXTENSIONS = (".conda", ".tar.bz2")

BUILD_FOR_ARCH_DEFAULT_VALUES = {
    "emscripten-wasm32": True,
    "emscripten-wasm64": True,
}
