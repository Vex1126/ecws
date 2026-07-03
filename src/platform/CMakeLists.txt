# EC workstation platform layer (shell, daemon, QML compat).
# Formerly under qt_commons/; consumes BentchtopCore/Platform like ms-workstation.

include("${CMAKE_SOURCE_DIR}/cmake/EcHostBentchtop.cmake")

add_subdirectory(qt-log)
add_subdirectory(qt-base)
add_subdirectory(qt-daemon)
