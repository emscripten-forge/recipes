"""Regenerate patches/<subdir>/patch_instructions.json for the 6x channel.

Run it by hand, commit the result and bump the recipe version:

    python gen_patch_json.py

prefix.dev replaces the previous patch package with the newest one, so the
json files must always hold the full set of instructions. Entries already in
the files are therefore kept, and only new ones are added.

Current patches
---------------
python_abi pin: recipes with `python-dev` (not `python`) in host did not get
python's `python_abi` run_export before python-dev build 9 (2026-12-07). Their
`py314` builds depend on a bare `python` or on no python at all, so a solver
could combine them with another Python version.
"""
import json
import urllib.request
from pathlib import Path

CHANNEL = "https://repo.prefix.dev/emscripten-forge/6x/"
SUBDIRS = ("emscripten-wasm32", "emscripten-wasm64")
PATCH_DIR = Path(__file__).parent / "patches"

PYTHON_ABI_PIN = "python_abi 3.14.* *_cp314"
# `py314` in the build string (python was a build tool), but the package
# installs nothing below lib/python3.14: no pin wanted.
NOT_PYTHON = {
    "cpuinfo-static", "executorch-cpp-static", "gap-static", "gdcm-static",
    "libsingular-static", "libtorch", "lie", "petsc-static", "pybind11_json",
    "singular", "singular-data", "tokenizers-cpp-static",
}


def name_of(dep):
    return dep.split()[0]


def python_abi_patch(record):
    """Return the new depends list, or None when the record is fine."""
    if "py314" not in record["build"] or record["name"] in NOT_PYTHON:
        return None
    depends = list(record.get("depends", []))
    if any(name_of(d) == "python_abi" for d in depends):
        return None
    python = [d for d in depends if name_of(d) == "python"]
    if any("<" in d or "*" in d for d in python):
        return None
    if not python:
        depends.append("python")
    return depends + [PYTHON_ABI_PIN]


for subdir in SUBDIRS:
    request = urllib.request.Request(CHANNEL + subdir + "/repodata.json", headers={"User-Agent": "curl/8"})
    repodata = json.load(urllib.request.urlopen(request))

    path = PATCH_DIR / subdir / "patch_instructions.json"
    if path.exists():
        instructions = json.loads(path.read_text())
    else:
        instructions = {"packages": {}, "packages.conda": {}, "remove": []}

    added = 0
    for key in ("packages", "packages.conda"):
        for filename, record in repodata.get(key, {}).items():
            depends = python_abi_patch(record)
            if depends is not None and filename not in instructions[key]:
                instructions[key][filename] = {"depends": depends}
                added += 1

    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(instructions, indent=1, sort_keys=True) + "\n")
    total = len(instructions["packages"]) + len(instructions["packages.conda"])
    print(f"{subdir}: {added} added, {total} patched builds in total")
