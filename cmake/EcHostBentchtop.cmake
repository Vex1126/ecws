# Resolve and consume installed BentchtopCore + BentchtopPlatform (L0/L1).
# MS_EC_USE_BENTCHTOP_PACKAGES is defined in the root CMakeLists.txt.

if(NOT MS_EC_USE_BENTCHTOP_PACKAGES)
    message(STATUS "ec-host: MS_EC_USE_BENTCHTOP_PACKAGES=OFF — skipping find_package(BentchtopPlatform)")
    return()
endif()

function(_ec_host_prepend_prefix_path _prefix)
    if(NOT _prefix OR NOT EXISTS "${_prefix}")
        return()
    endif()
    list(FIND CMAKE_PREFIX_PATH "${_prefix}" _idx)
    if(_idx EQUAL -1)
        list(PREPEND CMAKE_PREFIX_PATH "${_prefix}")
        set(CMAKE_PREFIX_PATH "${CMAKE_PREFIX_PATH}" CACHE STRING "CMake prefix path" FORCE)
    endif()
endfunction()

function(_ec_host_has_bentchtop_core_config _prefix _out_var)
    if(NOT _prefix OR NOT EXISTS "${_prefix}")
        set(${_out_var} FALSE PARENT_SCOPE)
        return()
    endif()
    if(EXISTS "${_prefix}/lib/cmake/BentchtopCore/BentchtopCoreConfig.cmake")
        set(${_out_var} TRUE PARENT_SCOPE)
    else()
        set(${_out_var} FALSE PARENT_SCOPE)
    endif()
endfunction()

function(_ec_host_has_bentchtop_platform_config _prefix _out_var)
    if(NOT _prefix OR NOT EXISTS "${_prefix}")
        set(${_out_var} FALSE PARENT_SCOPE)
        return()
    endif()
    if(EXISTS "${_prefix}/lib/cmake/BentchtopPlatform/BentchtopPlatformConfig.cmake")
        set(${_out_var} TRUE PARENT_SCOPE)
    else()
        set(${_out_var} FALSE PARENT_SCOPE)
    endif()
endfunction()

set(_ec_bentchtop_core_prefix "")
set(_ec_bentchtop_platform_prefix "")

if(DEFINED BENTCHTOP_PREFIX AND NOT BENTCHTOP_PREFIX STREQUAL "")
    set(_ec_bentchtop_platform_prefix "${BENTCHTOP_PREFIX}")
elseif(DEFINED ENV{BENTCHTOP_PREFIX} AND NOT "$ENV{BENTCHTOP_PREFIX}" STREQUAL "")
    set(_ec_bentchtop_platform_prefix "$ENV{BENTCHTOP_PREFIX}")
endif()

if(DEFINED BENTCHTOP_CORE_PREFIX AND NOT BENTCHTOP_CORE_PREFIX STREQUAL "")
    set(_ec_bentchtop_core_prefix "${BENTCHTOP_CORE_PREFIX}")
elseif(DEFINED ENV{BENTCHTOP_CORE_PREFIX} AND NOT "$ENV{BENTCHTOP_CORE_PREFIX}" STREQUAL "")
    set(_ec_bentchtop_core_prefix "$ENV{BENTCHTOP_CORE_PREFIX}")
endif()

# MSCommonSuite run.py install layout: build/core-prefix + build/platform-prefix (siblings).
if(_ec_bentchtop_platform_prefix AND NOT _ec_bentchtop_core_prefix)
    get_filename_component(_platform_parent "${_ec_bentchtop_platform_prefix}" DIRECTORY)
    set(_sibling_core "${_platform_parent}/core-prefix")
    _ec_host_has_bentchtop_core_config("${_sibling_core}" _has_sibling_core)
    if(_has_sibling_core)
        set(_ec_bentchtop_core_prefix "${_sibling_core}")
    endif()
    unset(_platform_parent _sibling_core _has_sibling_core)
endif()

if(NOT _ec_bentchtop_platform_prefix OR NOT _ec_bentchtop_core_prefix)
    set(_ec_bentchtop_platform_candidates
        "${CMAKE_SOURCE_DIR}/build/bentchtop-prefix"
        "${CMAKE_SOURCE_DIR}/../MSPlatform/MSCommonSuite/build/platform-prefix"
    )
    set(_ec_bentchtop_core_candidates
        "${CMAKE_SOURCE_DIR}/build/bentchtop-core-prefix"
        "${CMAKE_SOURCE_DIR}/../MSPlatform/MSCommonSuite/build/core-prefix"
        "${CMAKE_SOURCE_DIR}/../MSPlatform/MSPlatformCore/build-sdk"
    )
    foreach(_candidate IN LISTS _ec_bentchtop_platform_candidates)
        _ec_host_has_bentchtop_platform_config("${_candidate}" _has_platform)
        if(_has_platform AND NOT _ec_bentchtop_platform_prefix)
            set(_ec_bentchtop_platform_prefix "${_candidate}")
        endif()
    endforeach()
    foreach(_candidate IN LISTS _ec_bentchtop_core_candidates)
        _ec_host_has_bentchtop_core_config("${_candidate}" _has_core)
        if(_has_core AND NOT _ec_bentchtop_core_prefix)
            set(_ec_bentchtop_core_prefix "${_candidate}")
        endif()
    endforeach()
    unset(_ec_bentchtop_platform_candidates _ec_bentchtop_core_candidates _candidate _has_platform _has_core)
endif()

if(_ec_bentchtop_core_prefix)
    _ec_host_prepend_prefix_path("${_ec_bentchtop_core_prefix}")
    set(BENTCHTOP_CORE_PREFIX "${_ec_bentchtop_core_prefix}" CACHE PATH "BentchtopCore install prefix")
    message(STATUS "ec-host: BentchtopCore prefix = ${BENTCHTOP_CORE_PREFIX}")
endif()

if(_ec_bentchtop_platform_prefix)
    _ec_host_prepend_prefix_path("${_ec_bentchtop_platform_prefix}")
    set(BENTCHTOP_PREFIX "${_ec_bentchtop_platform_prefix}" CACHE PATH "BentchtopPlatform install prefix")
    message(STATUS "ec-host: BentchtopPlatform prefix = ${BENTCHTOP_PREFIX}")
endif()

unset(_ec_bentchtop_core_prefix)
unset(_ec_bentchtop_platform_prefix)

find_package(BentchtopPlatform REQUIRED)

if(BentchtopPlatform_DIR)
    get_filename_component(_btp_pkg_cmake_dir "${BentchtopPlatform_DIR}" REALPATH)
    get_filename_component(_btp_pkg_cmake_parent "${_btp_pkg_cmake_dir}" DIRECTORY)
    get_filename_component(_btp_pkg_lib_dir "${_btp_pkg_cmake_parent}" DIRECTORY)
    get_filename_component(_btp_pkg_prefix "${_btp_pkg_lib_dir}" DIRECTORY)
    set(BENTCHTOP_PLATFORM_PACKAGE_QML_ROOT "${_btp_pkg_prefix}/qml/Bentchtop"
        CACHE INTERNAL "Installed BentchtopPlatform QML module root")
    if(NOT BENTCHTOP_PREFIX OR BENTCHTOP_PREFIX STREQUAL "")
        set(BENTCHTOP_PREFIX "${_btp_pkg_prefix}" CACHE PATH "BentchtopPlatform install prefix" FORCE)
    endif()
endif()

message(STATUS "ec-host: BentchtopPlatform ${BentchtopPlatform_VERSION} via ${BentchtopPlatform_DIR}")
