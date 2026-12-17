cmake_minimum_required(VERSION 3.15)
project(utfcpp_test CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(utf8cpp CONFIG REQUIRED)

add_executable(test_utfcpp test_utfcpp.cpp)
target_link_libraries(test_utfcpp PRIVATE utf8cpp::utf8cpp)
