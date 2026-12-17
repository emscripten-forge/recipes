cmake_minimum_required(VERSION 3.15)
project(cxxopts_test CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(cxxopts CONFIG REQUIRED)

add_executable(test_cxxopts test_cxxopts.cpp)
target_link_libraries(test_cxxopts PRIVATE cxxopts::cxxopts)
