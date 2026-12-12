echo "DIR" $(pwd)

mkdir -p build
cd build

# print all arguments passed to the script
echo "Arguments:" $@
# print first argument
echo "First argument:" $1

WHICH_PART=$1

export CMAKE_PREFIX_PATH=$PREFIX 
export CMAKE_SYSTEM_PREFIX_PATH=$PREFIX 

echo "CXX" $CXX
echo "CC" $CC

export CC=emcc
export CXX=em++


# cp $BUILD_PREFIX/share/gnuconfig/config.* .

# pyjs >= 4.2 also links expat/mpdec/hacl from lib/python<ver>/static/ (6x layout); on 4x
# python they are already part of libpython
sed -i '/python${PY_VERSION}\/static\//d' ../CMakeLists.txt

# Configure step
emmake cmake ${CMAKE_ARGS} ..  \
    -DCMAKE_BUILD_TYPE=Release      \
    -DCMAKE_PREFIX_PATH=$PREFIX     \
    -DCMAKE_INSTALL_PREFIX=$PREFIX  \
    -DBUILD_RUNTIME_BROWSER=ON \
    -DBUILD_RUNTIME_NODE=OFF \
    -DPY_VERSION=3.13 \
    -DPython_INCLUDE_DIR=$PREFIX/include/python3.13 \
    -DZLIB_INCLUDE_DIR=$PREFIX/include \
    -DZLIB_LIBRARY=$PREFIX/lib/libz.a  \
    -DCMAKE_TOOLCHAIN_FILE=$EMSCRIPTEN_FORGE_EMSDK_DIR/upstream/emscripten/cmake/Modules/Platform/Emscripten.cmake


# Build step
emmake make
emmake make install


# if WHICH_PART is RT, then we delete a lot of unneeded files to keep the package small
if [ "$WHICH_PART" == "RT" ]; then
    echo "Cleaning up unneeded files for RT build"
    rm $PREFIX/lib/libpyjs.a
    rm -rf $PREFIX/lib/cmake
    rm -rf $PREFIX/lib_js
    rm -rf $PREFIX/include
fi