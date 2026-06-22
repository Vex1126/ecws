# EC workstation platform layer (shell, daemon, QML compat).
# Formerly under qt_commons/; consumes BentchtopCore/Platform like ms-workstation.

include("${CMAKE_SOURCE_DIR}/cmake/EcHostBentchtop.cmake")

add_subdirectory(qt-log)
add_subdirectory(qml-benchtop)
add_subdirectory(qt-base)
add_subdirectory(qt-daemon)

if(MS_EC_ENABLE_LICENSE_CLIENT AND EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/qt-license-client/CMakeLists.txt")
    find_package(OpenSSL QUIET)
    if(OpenSSL_FOUND)
        add_subdirectory(qt-license-client)
    else()
        message(WARNING "OpenSSL not found; skipping qt-license-client")
    endif()
endif()
