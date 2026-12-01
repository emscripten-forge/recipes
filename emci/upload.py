import contextlib
import tarfile
import tempfile
import zipfile
from pathlib import Path
import yaml
from .constants import DEFAULT_EMSCRIPTEN_FORGE_CHANNEL

PKG_EXTENSIONS = (".conda", ".tar.bz2")


@contextlib.contextmanager
def extract_pkg_info(pkg_file):
    """
    Extract the `info/` folder of a conda package (.conda or .tar.bz2)
    into a temporary directory and yield that directory.
    """
    pkg_file = str(pkg_file)
    with tempfile.TemporaryDirectory() as tmp_dir:
        if pkg_file.endswith(".conda"):
            # a .conda file is a zip holding info-*.tar.zst and pkg-*.tar.zst
            # (reading zst needs python >= 3.14)
            with zipfile.ZipFile(pkg_file) as zf:
                info_name = next(
                    n for n in zf.namelist()
                    if n.startswith("info-") and n.endswith(".tar.zst")
                )
                with zf.open(info_name) as f, tarfile.open(fileobj=f, mode="r:zst") as tar:
                    tar.extractall(tmp_dir, filter="data")
        elif pkg_file.endswith(".tar.bz2"):
            with tarfile.open(pkg_file, mode="r:bz2") as tar:
                members = [m for m in tar if m.name.startswith("info/")]
                tar.extractall(tmp_dir, members=members, filter="data")
        else:
            raise ValueError(f"Unsupported package format: {pkg_file}")
        yield Path(tmp_dir)


def extract_channel_from_pkg(pkg_file):
    """
    Extract the channel from a conda package file.

    Args:
        pkg_file (str): Path to the conda package file (.conda or .tar.bz2).

    Returns:
        str: The extracted channel name.
    """
    with extract_pkg_info(pkg_file) as tmp_dir:
        recipe_yaml_path = tmp_dir / "info" / "recipe" / "recipe.yaml"
        if not recipe_yaml_path.exists():
            raise FileNotFoundError(f"recipe.yaml not found in {pkg_file}")

        with open(recipe_yaml_path, "r") as f:
            recipe_data = yaml.safe_load(f)

        # Extract the channel from extra section
        extra_section = recipe_data.get("extra", {})
        return extra_section.get("channel", DEFAULT_EMSCRIPTEN_FORGE_CHANNEL)
