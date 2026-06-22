cmake_minimum_required(VERSION 3.16)

# 项目信息
project(license-client
    VERSION 1.0.0
    DESCRIPTION "License客户端库 - 用于验证License的C++库"
    LANGUAGES CXX
)

# 设置C++标准 - 要求C++17
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# Qt自动处理
set(CMAKE_AUTOUIC ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)

# 查找Qt - 要求Qt 6.5或更高版本
find_package(QT NAMES Qt6 REQUIRED COMPONENTS Core Network)
find_package(Qt6 REQUIRED COMPONENTS Core Network)

# 检查Qt版本（要求Qt 6.5+）
if(QT_VERSION_MAJOR LESS 6 OR (QT_VERSION_MAJOR EQUAL 6 AND QT_VERSION_MINOR LESS 5))
    message(FATAL_ERROR "Qt 6.5 or higher is required. Found Qt ${QT_VERSION_MAJOR}.${QT_VERSION_MINOR}.${QT_VERSION_PATCH}")
endif()

message(STATUS "Found Qt ${QT_VERSION_MAJOR}.${QT_VERSION_MINOR}.${QT_VERSION_PATCH}")

# ---------------------------------------------------------------------------
# OpenSSL：须与当前 macOS 目标架构一致（例如在 Apple 硅上构建 x86_64 时不能链接 /opt/homebrew 的 arm64 库）
# ---------------------------------------------------------------------------
function(ms_get_imported_location _target _out_var)
    set(_loc "")
    foreach(_prop IN ITEMS IMPORTED_LOCATION IMPORTED_LOCATION_RELEASE IMPORTED_LOCATION_DEBUG IMPORTED_LOCATION_RELWITHDEBINFO)
        get_target_property(_tmp ${_target} ${_prop})
        if(_tmp)
            set(_loc "${_tmp}")
            break()
        endif()
    endforeach()
    set(${_out_var} "${_loc}" PARENT_SCOPE)
endfunction()

function(ms_is_binary_arch_compatible _bin_path _out_var)
    set(_ok TRUE)
    if(APPLE AND EXISTS "${_bin_path}")
        execute_process(COMMAND lipo -archs "${_bin_path}"
                        OUTPUT_VARIABLE _archs
                        ERROR_QUIET
                        OUTPUT_STRIP_TRAILING_WHITESPACE)
        set(_target_archs "${CMAKE_OSX_ARCHITECTURES}")
        if(NOT _target_archs)
            execute_process(COMMAND uname -m OUTPUT_VARIABLE _host_arch OUTPUT_STRIP_TRAILING_WHITESPACE)
            if(_host_arch STREQUAL "arm64")
                set(_target_archs "arm64")
            else()
                set(_target_archs "x86_64")
            endif()
        endif()
        list(GET _target_archs 0 _first_arch)
        string(FIND "${_archs}" "${_first_arch}" _idx)
        if(_idx EQUAL -1)
            set(_ok FALSE)
        endif()
    endif()
    set(${_out_var} "${_ok}" PARENT_SCOPE)
endfunction()

macro(ms_clear_openssl_find_cache)
    unset(OpenSSL_FOUND CACHE)
    unset(OPENSSL_INCLUDE_DIR CACHE)
    unset(OPENSSL_SSL_LIBRARY CACHE)
    unset(OPENSSL_CRYPTO_LIBRARY CACHE)
    unset(OPENSSL_LIBRARIES CACHE)
    unset(OPENSSL_VERSION CACHE)
    unset(OPENSSL_APPLINK_SOURCE CACHE)
    unset(OPENSSL_CRYPTO_LIBRARY_RELEASE CACHE)
    unset(OPENSSL_CRYPTO_LIBRARY_DEBUG CACHE)
    unset(OPENSSL_SSL_LIBRARY_RELEASE CACHE)
    unset(OPENSSL_SSL_LIBRARY_DEBUG CACHE)
endmacro()

set(DEFAULT_OPENSSL_ROOT "E:/msys64/mingw64")
set(_openssl_roots)

# 1) 用户显式指定（优先尝试，若不匹配目标架构则继续尝试后续路径）
if(DEFINED OPENSSL_ROOT_DIR AND NOT OPENSSL_ROOT_DIR STREQUAL "")
    list(APPEND _openssl_roots "${OPENSSL_ROOT_DIR}")
endif()

# 2) macOS：按目标架构优先匹配 Homebrew 前缀；x86_64 构建须使用 /usr/local 下 Intel 版 OpenSSL
if(APPLE)
    if(CMAKE_OSX_ARCHITECTURES MATCHES "x86_64")
        list(APPEND _openssl_roots
            "/usr/local/opt/openssl@3"
            "/usr/local/opt/openssl")
        # 若机器上仅有 Apple 硅版 Homebrew，仍会探测到库，但架构校验会失败并给出明确提示
        list(APPEND _openssl_roots
            "/opt/homebrew/opt/openssl@3"
            "/opt/homebrew/opt/openssl")
    else()
        list(APPEND _openssl_roots
            "/opt/homebrew/opt/openssl@3"
            "/opt/homebrew/opt/openssl"
            "/usr/local/opt/openssl@3"
            "/usr/local/opt/openssl")
    endif()
endif()

# 3) 环境变量
if(DEFINED ENV{OPENSSL_ROOT_DIR} AND NOT "$ENV{OPENSSL_ROOT_DIR}" STREQUAL "")
    list(APPEND _openssl_roots "$ENV{OPENSSL_ROOT_DIR}")
endif()

# 4) MSYS2
list(APPEND _openssl_roots "${DEFAULT_OPENSSL_ROOT}")
if(WIN32)
    list(APPEND _openssl_roots
        "C:/msys64/mingw64"
        "D:/msys64/mingw64"
    )
endif()

# 路径规范化并去重
set(_normalized_roots)
foreach(_path IN LISTS _openssl_roots)
    string(REPLACE "\\" "/" _path "${_path}")
    if(_path MATCHES "^([A-Za-z]);/(.+)$")
        set(_path "${CMAKE_MATCH_1}:/${CMAKE_MATCH_2}")
    endif()
    if(EXISTS "${_path}")
        list(APPEND _normalized_roots "${_path}")
    endif()
endforeach()
list(REMOVE_DUPLICATES _normalized_roots)

set(_openssl_accepted FALSE)
foreach(_root IN LISTS _normalized_roots)
    ms_clear_openssl_find_cache()
    set(OPENSSL_ROOT_DIR "${_root}" CACHE PATH "OpenSSL root directory" FORCE)
    find_package(OpenSSL QUIET)
    if(OpenSSL_FOUND AND TARGET OpenSSL::Crypto)
        if(APPLE)
            ms_get_imported_location(OpenSSL::Crypto _lc_crypto)
            ms_is_binary_arch_compatible("${_lc_crypto}" _lc_ok)
            if(_lc_ok)
                set(_openssl_accepted TRUE)
                break()
            else()
                message(WARNING "license-client: skipping OpenSSL (arch mismatch with build target): ${_lc_crypto}")
            endif()
        else()
            set(_openssl_accepted TRUE)
            break()
        endif()
    endif()
endforeach()

# 非 Apple：若上述路径均未命中，再尝试一次系统默认搜索
if(NOT _openssl_accepted AND NOT APPLE)
    ms_clear_openssl_find_cache()
    unset(OPENSSL_ROOT_DIR CACHE)
    find_package(OpenSSL QUIET)
    if(OpenSSL_FOUND)
        set(_openssl_accepted TRUE)
    endif()
endif()

if(NOT _openssl_accepted)
    message(FATAL_ERROR
        "OpenSSL not found or not usable for this target.\n"
        "Tried:\n"
        "  ${_normalized_roots}\n"
        "On macOS x86_64 (Rosetta) builds, install Intel Homebrew OpenSSL, e.g.:\n"
        "  arch -x86_64 /bin/bash -c \"$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)\"\n"
        "  # then: brew install openssl@3  (under /usr/local)\n"
        "Or build for native arm64: -DCMAKE_OSX_ARCHITECTURES=arm64\n"
        "You can also set OPENSSL_ROOT_DIR to a root that contains matching libcrypto/libssl."
    )
endif()

message(STATUS "Found OpenSSL: ${OPENSSL_VERSION}")
if(DEFINED OPENSSL_ROOT_DIR AND NOT OPENSSL_ROOT_DIR STREQUAL "")
    message(STATUS "OpenSSL_ROOT_DIR: ${OPENSSL_ROOT_DIR}")
endif()
message(STATUS "  Include: ${OPENSSL_INCLUDE_DIR}")
message(STATUS "  SSL Library: ${OPENSSL_SSL_LIBRARY}")
message(STATUS "  Crypto Library: ${OPENSSL_CRYPTO_LIBRARY}")

# 库源文件列表
set(LICENSE_CLIENT_SOURCES
    license-client_global.h
    licenseinfo.h
    licenseinfo.cpp
    verificationresult.h
    verificationresult.cpp
    hardwareutils.h
    hardwareutils.cpp
    licenseutils.h
    licenseutils.cpp
    licenseclient.h
    licenseclient.cpp
)

# 创建共享库
add_library(license-client SHARED ${LICENSE_CLIENT_SOURCES})

# 设置版本信息
set_target_properties(license-client PROPERTIES
    VERSION ${PROJECT_VERSION}
    SOVERSION ${PROJECT_VERSION_MAJOR}
    OUTPUT_NAME "license-client"
    PUBLIC_HEADER "licenseclient.h;licenseinfo.h;verificationresult.h;license-client_global.h"
)

# Windows特定设置
if(WIN32)
    set_target_properties(license-client PROPERTIES
        PREFIX ""
        WINDOWS_EXPORT_ALL_SYMBOLS ON
    )
endif()

# 链接库 - 使用Qt6命名空间
target_link_libraries(license-client PRIVATE 
    Qt6::Core
    Qt6::Network
    OpenSSL::SSL
    OpenSSL::Crypto
)

# 编译定义
target_compile_definitions(license-client 
    PRIVATE LICENSE_CLIENT_LIBRARY
    PUBLIC LICENSE_CLIENT_VERSION_MAJOR=${PROJECT_VERSION_MAJOR}
    PUBLIC LICENSE_CLIENT_VERSION_MINOR=${PROJECT_VERSION_MINOR}
    PUBLIC LICENSE_CLIENT_VERSION_PATCH=${PROJECT_VERSION_PATCH}
)

# 设置包含目录
target_include_directories(license-client PUBLIC
    $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}>
    $<INSTALL_INTERFACE:include>
)

# 安装规则
include(GNUInstallDirs)

install(TARGETS license-client
    EXPORT license-clientTargets
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
    ARCHIVE DESTINATION ${CMAKE_INSTALL_LIBDIR}
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
    PUBLIC_HEADER DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/license-client
)

install(EXPORT license-clientTargets
    FILE license-clientTargets.cmake
    NAMESPACE license-client::
    DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/license-client
)

# 安装头文件
install(FILES
    licenseclient.h
    licenseinfo.h
    verificationresult.h
    license-client_global.h
    DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/license-client
)

# 创建配置文件（可选，用于CMake包管理）
if(EXISTS ${CMAKE_CURRENT_SOURCE_DIR}/license-clientConfig.cmake.in)
    include(CMakePackageConfigHelpers)
    write_basic_package_version_file(
        ${CMAKE_CURRENT_BINARY_DIR}/license-clientConfigVersion.cmake
        VERSION ${PROJECT_VERSION}
        COMPATIBILITY AnyNewerVersion
    )

    configure_package_config_file(
        ${CMAKE_CURRENT_SOURCE_DIR}/license-clientConfig.cmake.in
        ${CMAKE_CURRENT_BINARY_DIR}/license-clientConfig.cmake
        INSTALL_DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/license-client
    )

    install(FILES
        ${CMAKE_CURRENT_BINARY_DIR}/license-clientConfig.cmake
        ${CMAKE_CURRENT_BINARY_DIR}/license-clientConfigVersion.cmake
        DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/license-client
    )
endif()

# 显示配置信息
message(STATUS "License Client Configuration:")
message(STATUS "  Version: ${PROJECT_VERSION}")
message(STATUS "  C++ Standard: ${CMAKE_CXX_STANDARD}")
message(STATUS "  Qt Version: ${QT_VERSION_MAJOR}.${QT_VERSION_MINOR}.${QT_VERSION_PATCH}")
message(STATUS "  Build Type: ${CMAKE_BUILD_TYPE}")
message(STATUS "  Install Prefix: ${CMAKE_INSTALL_PREFIX}")
