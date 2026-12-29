cmake_minimum_required(VERSION 3.20)
project(llama_tests CXX)

set(CMAKE_CXX_STANDARD 17)

find_package(llama REQUIRED)
add_executable(test_llama test_llama.cpp)
target_link_libraries(test_llama PRIVATE llama)
target_link_options(test_llama PRIVATE -sNODERAWFS=1)
set_target_properties(test_llama PROPERTIES SUFFIX ".js")
