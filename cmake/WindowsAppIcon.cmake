# Generate app.ico from logo.png (or logo.jpg) and wire Windows executable / CPack NSIS icons.
get_property(_ec_host_app_icon_included GLOBAL PROPERTY EC_HOST_WINDOWS_APP_ICON_INCLUDED)
if(_ec_host_app_icon_included)
    return()
endif()
set_property(GLOBAL PROPERTY EC_HOST_WINDOWS_APP_ICON_INCLUDED TRUE)

if(NOT WIN32)
    return()
endif()

find_package(Python3 COMPONENTS Interpreter QUIET)

if(EXISTS "${CMAKE_SOURCE_DIR}/logo.png")
    set(EC_HOST_APP_ICON_SOURCE "${CMAKE_SOURCE_DIR}/logo.png")
elseif(EXISTS "${CMAKE_SOURCE_DIR}/logo.jpg")
    set(EC_HOST_APP_ICON_SOURCE "${CMAKE_SOURCE_DIR}/logo.jpg")
else()
    set(EC_HOST_APP_ICON_SOURCE "")
endif()
set(EC_HOST_APP_ICON_ICO "${CMAKE_BINARY_DIR}/generated/app.ico")
set(EC_HOST_APP_ICON_BIN "${CMAKE_BINARY_DIR}/bin/app.ico")
set(EC_HOST_APP_ICON_BMP "${CMAKE_BINARY_DIR}/generated/installer_banner.bmp")
set(EC_HOST_APP_ICON_RC "${CMAKE_BINARY_DIR}/generated/app_icon.rc")

# windres treats backslashes as escapes in .rc; use CMake forward-slash paths.
file(TO_CMAKE_PATH "${EC_HOST_APP_ICON_ICO}" EC_HOST_APP_ICON_ICO)
configure_file(
    "${CMAKE_SOURCE_DIR}/cmake/app_icon.rc.in"
    "${EC_HOST_APP_ICON_RC}"
    @ONLY
)

if(NOT Python3_EXECUTABLE OR EC_HOST_APP_ICON_SOURCE STREQUAL "")
    if(EC_HOST_APP_ICON_SOURCE STREQUAL "")
        message(WARNING "WindowsAppIcon: logo.png / logo.jpg not found in ${CMAKE_SOURCE_DIR}")
    else()
        message(WARNING "WindowsAppIcon: Python3 not found; skip app.ico generation")
    endif()
    return()
endif()

add_custom_command(
    OUTPUT "${EC_HOST_APP_ICON_ICO}" "${EC_HOST_APP_ICON_BMP}" "${EC_HOST_APP_ICON_BIN}"
    COMMAND ${CMAKE_COMMAND} -E make_directory "${CMAKE_BINARY_DIR}/bin"
    COMMAND ${Python3_EXECUTABLE}
        "${CMAKE_SOURCE_DIR}/scripts/generate_app_icon.py"
        --source "${EC_HOST_APP_ICON_SOURCE}"
        --output "${EC_HOST_APP_ICON_ICO}"
        --banner-output "${EC_HOST_APP_ICON_BMP}"
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
        "${EC_HOST_APP_ICON_ICO}"
        "${EC_HOST_APP_ICON_BIN}"
    DEPENDS
        "${CMAKE_SOURCE_DIR}/scripts/generate_app_icon.py"
        "${EC_HOST_APP_ICON_SOURCE}"
    COMMENT "Generate app.ico and installer_banner.bmp from logo.png"
    VERBATIM
)

add_custom_target(ec_host_app_icon
    DEPENDS "${EC_HOST_APP_ICON_ICO}" "${EC_HOST_APP_ICON_BMP}" "${EC_HOST_APP_ICON_BIN}"
)

function(ec_host_apply_windows_app_icon target)
    if(NOT TARGET ${target} OR NOT TARGET ec_host_app_icon)
        return()
    endif()
    add_dependencies(${target} ec_host_app_icon)
    target_sources(${target} PRIVATE "${EC_HOST_APP_ICON_RC}")
endfunction()
