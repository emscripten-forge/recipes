"""Replacement for torchvision's setup.py: pure packaging of the Python sources and of the
prebuilt extension libraries (setup.py imports torch, which cannot run while cross-compiling)."""
import os
from pathlib import Path

from setuptools import find_packages, setup

root = Path(__file__).parent
version = os.environ["BUILD_VERSION"]

setup(
    name="torchvision",
    version=version,
    author="PyTorch Core Team",
    url="https://github.com/pytorch/vision",
    description="image and video datasets and models for torch deep learning",
    license="BSD",
    packages=find_packages(exclude=("test",)),
    package_data={"torchvision": ["*.so"]},
    zip_safe=False,
    install_requires=["numpy", "torch >= 2.14.0", "pillow >= 5.3.0, != 8.3.*"],
    extras_require={"gdown": ["gdown>=4.7.3"], "scipy": ["scipy"]},
    python_requires=">=3.11,!=3.14.1",
)
