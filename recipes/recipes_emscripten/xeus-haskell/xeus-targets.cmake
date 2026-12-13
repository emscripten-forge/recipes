# The xeus 6 package exports both shared and static imported targets.
# CMake must accept both declarations even though we link only xeus-static.
set_property(GLOBAL PROPERTY TARGET_SUPPORTS_SHARED_LIBS TRUE)
