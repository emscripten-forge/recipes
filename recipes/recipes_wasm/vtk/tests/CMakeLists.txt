cmake_minimum_required(VERSION 3.16)
project(vtk_smoke LANGUAGES C CXX)

find_package(VTK REQUIRED COMPONENTS CommonCore FiltersSources FiltersHyperTree IOXML)
add_executable(smoke smoke.cpp)
target_link_libraries(smoke PRIVATE VTK::CommonCore VTK::FiltersSources VTK::FiltersHyperTree VTK::IOXML)
