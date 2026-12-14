#!/bin/bash

set -eux

# Bundle cockle and the browser side of cockle-tester using rspack, as cockle's own tests do.
# cockle is not published as a bundle, and its web workers must be bundled as classic workers.
cp $RECIPE_DIR/package.json $RECIPE_DIR/rspack.config.js $RECIPE_DIR/cockle_tester_web.js .
npm install @jupyterlite/cockle@${PKG_VERSION}
npx rspack build

SHARE_DIR=$PREFIX/share/cockle-tester
mkdir -p $SHARE_DIR $PREFIX/bin

cp -r dist $SHARE_DIR/dist
cp $RECIPE_DIR/index.html $SHARE_DIR/dist/index.html
cp node_modules/@jupyterlite/cockle/cockle-config-base.json $SHARE_DIR/cockle-config-base.json
cp $RECIPE_DIR/cockle_tester.mjs $SHARE_DIR/cockle_tester.mjs

cp $RECIPE_DIR/cockle-tester.sh $PREFIX/bin/cockle-tester
chmod +x $PREFIX/bin/cockle-tester
