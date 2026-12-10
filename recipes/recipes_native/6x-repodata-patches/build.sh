#!/bin/bash
set -e
# layout wanted by prefix.dev: <subdir>/patch_instructions.json at the root
cp -r $RECIPE_DIR/patches/* $PREFIX/
