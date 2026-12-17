# SDL3 is not a package: it is emscripten's sdl3 port, linked into the pyjs
# runtime (the main module). A static library for side modules only needs its
# headers; -sUSE_SDL=3 adds their include path (and fetches the port).
add_library(SDL3::Headers INTERFACE IMPORTED)
target_compile_options(SDL3::Headers INTERFACE -sUSE_SDL=3)
add_library(SDL3::SDL3 INTERFACE IMPORTED)
target_link_libraries(SDL3::SDL3 INTERFACE SDL3::Headers)
