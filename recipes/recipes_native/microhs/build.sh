#!/bin/bash
set -euxo pipefail

make CC="$CC" bin/mhs libexec/cpphs
dest="$PREFIX/share/microhs"
mkdir -p "$dest"/{bin,generated,libexec}
cp bin/mhs "$dest/bin/"
cp libexec/cpphs "$dest/libexec/"
cp generated/base.pkg "$dest/generated/"
cp -R mhs.conf mhs src lib "$dest/"
