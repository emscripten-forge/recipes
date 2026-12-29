#!/bin/bash
set -euxo pipefail

# The build system asks ppl-config for the flags of PPL. The one in ppl-static
# is a Node.js script without its .wasm file and does not run, so we provide a replacement
cat > "$SRC_DIR/ppl-config" <<SCRIPT
#!/bin/sh
case "\$1" in
    --cppflags) echo "-I$PREFIX/include" ;;
    --prefix) echo "$PREFIX" ;;
    --version) echo "$(sed -n 's/^#define PPL_VERSION "\(.*\)"$/\1/p' "$PREFIX/include/ppl.hh")" ;;
    *) exit 1 ;;
esac
SCRIPT
chmod +x "$SRC_DIR/ppl-config"

cat > "$SRC_DIR/ppl.meson.cross" <<CROSS
[binaries]
ppl-config = '$SRC_DIR/ppl-config'
CROSS

# nofallback: never download and build the bundled copy of PPL
${PYTHON} -m pip install . ${PIP_ARGS} --no-build-isolation \
    -Csetup-args="--cross-file=$MESON_CROSS_PYTHON_FILE" \
    -Csetup-args="--cross-file=$SRC_DIR/ppl.meson.cross" \
    -Csetup-args="--wrap-mode=nofallback"
