# Builds torchvision's two stable-ABI extension libraries (no Python dependency, they are
# dlopen()ed with torch.ops.load_library). Replaces setup.py, which needs `import torch`
# and therefore cannot run in the cross-compilation environment.
cmake_minimum_required(VERSION 3.18)
project(torchvision_wasm LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

set(TV_SRC ${CMAKE_CURRENT_SOURCE_DIR}/torchvision/csrc)
# ABI stable w.r.t. torch 2.14 (see TORCH_TARGET_VERSION in setup.py)
set(TV_TARGET_VERSION 0x020e000000000000)

foreach(lib c10 torch torch_cpu)
  find_library(TORCH_${lib}_LIB NAMES ${lib} PATHS ${CMAKE_PREFIX_PATH} PATH_SUFFIXES lib REQUIRED)
  list(APPEND TORCH_LIBS ${TORCH_${lib}_LIB})
endforeach()
set(TORCH_INCLUDES ${CMAKE_PREFIX_PATH}/include ${CMAKE_PREFIX_PATH}/include/torch/csrc/api/include)

# --- _C_stable: operators ---------------------------------------------------
file(GLOB C_SOURCES ${TV_SRC}/*.cpp ${TV_SRC}/ops/*.cpp ${TV_SRC}/ops/cpu/*.cpp
     ${TV_SRC}/ops/quantized/cpu/*.cpp)
add_library(_C_stable SHARED ${C_SOURCES})
target_include_directories(_C_stable PRIVATE ${TV_SRC} ${TORCH_INCLUDES})
target_compile_definitions(_C_stable PRIVATE TORCH_TARGET_VERSION=${TV_TARGET_VERSION})
target_link_libraries(_C_stable PRIVATE ${TORCH_LIBS})

# --- image_stable: PNG / JPEG / GIF / WebP codecs ----------------------------------
file(GLOB IMG_SOURCES ${TV_SRC}/io/image/*.cpp ${TV_SRC}/io/image/cpu/*.cpp
     ${TV_SRC}/io/image/cpu/giflib/*.c ${TV_SRC}/io/image/cuda/*.cpp)
add_library(image_stable SHARED ${IMG_SOURCES})
target_include_directories(image_stable PRIVATE ${TV_SRC} ${TORCH_INCLUDES})
target_compile_definitions(image_stable PRIVATE TORCH_TARGET_VERSION=${TV_TARGET_VERSION}
                           PNG_FOUND=1 JPEG_FOUND=1 WEBP_FOUND=1)
find_library(PNG_LIB NAMES png REQUIRED)
find_library(JPEG_LIB NAMES jpeg REQUIRED)
find_library(WEBP_LIB NAMES webp REQUIRED)
find_library(SHARPYUV_LIB NAMES sharpyuv REQUIRED)
find_library(Z_LIB NAMES z REQUIRED)
target_link_libraries(image_stable PRIVATE ${TORCH_LIBS} ${PNG_LIB} ${JPEG_LIB} ${WEBP_LIB} ${SHARPYUV_LIB} ${Z_LIB})

# The statically linked libjpeg/libpng/giflib symbols must stay private: Pillow's _imaging side module
# exports its own (differently built) libjpeg, and the dynamic linker would resolve our calls and
# function pointers to it ("function signature mismatch" in jpeg encode/decode).
target_link_options(image_stable PRIVATE -Wl,-Bsymbolic)
target_link_options(_C_stable PRIVATE -Wl,-Bsymbolic)

# torch.ops.load_library() locates plain "<name>.so" next to torchvision/__init__.py
set_target_properties(_C_stable image_stable PROPERTIES
  PREFIX "" SUFFIX ".so" LIBRARY_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/out)
