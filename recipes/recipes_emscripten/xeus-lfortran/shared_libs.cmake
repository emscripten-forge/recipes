# xeus >= 6.2 exports its shared library target (libxeus.so); Emscripten's
# CMake platform file disables shared libs unless this property is set.
set_property(GLOBAL PROPERTY TARGET_SUPPORTS_SHARED_LIBS TRUE)
