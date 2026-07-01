cmake_minimum_required(VERSION 3.21)
project(equipment_connection LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

option(MS_EC_FORCE_CONDA_DEPS "Force /opt/anaconda3 dependency roots" OFF)
if(MS_EC_FORCE_CONDA_DEPS)
    if(DEFINED ENV{CONDA_PREFIX} AND EXISTS "$ENV{CONDA_PREFIX}")
        list(PREPEND CMAKE_PREFIX_PATH "$ENV{CONDA_PREFIX}")
        if(NOT DEFINED Protobuf_ROOT)
            set(Protobuf_ROOT "$ENV{CONDA_PREFIX}")
        endif()
        if(NOT DEFINED OPENSSL_ROOT_DIR)
            set(OPENSSL_ROOT_DIR "$ENV{CONDA_PREFIX}")
        endif()
    endif()
    if(EXISTS "/opt/anaconda3/lib/cmake/protobuf")
        list(PREPEND CMAKE_PREFIX_PATH "/opt/anaconda3")
        set(Protobuf_DIR "/opt/anaconda3/lib/cmake/protobuf" CACHE PATH "Forced protobuf config path" FORCE)
    endif()
    if(EXISTS "/opt/anaconda3/lib/cmake/absl")
        set(absl_DIR "/opt/anaconda3/lib/cmake/absl" CACHE PATH "Forced absl config path" FORCE)
    endif()
    if(EXISTS "/opt/anaconda3/lib/libcrypto.dylib")
        set(OPENSSL_ROOT_DIR "/opt/anaconda3" CACHE PATH "Forced OpenSSL root path" FORCE)
    endif()
endif()

find_package(Qt6 6.5 REQUIRED COMPONENTS Core Network Gui Qml Quick QuickControls2 Sql)

# ---------------------------------------------------------------------------
# Protobuf：避免在 Apple arm64 上误用 Anaconda 内的 x86_64 libprotobuf（架构不匹配）
# ---------------------------------------------------------------------------
if(APPLE AND NOT MS_EC_FORCE_CONDA_DEPS)
    # 彻底屏蔽 conda 前缀，避免先被其他子目录 find_package 到 conda 的 absl/protobuf，
    # 从而污染后续 protobuf::libprotobuf 的 INTERFACE 依赖（导致 arm64 链接缺符号）。
    list(APPEND CMAKE_IGNORE_PREFIX_PATH
        "/opt/anaconda3"
        "/opt/miniconda3"
        "/opt/miniforge"
        "/opt/conda")

    execute_process(COMMAND uname -m OUTPUT_VARIABLE _MS_EC_HOST_ARCH OUTPUT_STRIP_TRAILING_WHITESPACE)
    if(_MS_EC_HOST_ARCH STREQUAL "arm64")
        # 典型情况：CMakeCache 曾记下 Anaconda 的 Protobuf，与本机 arm64 目标不一致
        if(DEFINED Protobuf_LIBRARY_RELEASE)
            string(FIND "${Protobuf_LIBRARY_RELEASE}" "/opt/anaconda3/" _p1)
            string(FIND "${Protobuf_LIBRARY_RELEASE}" "/opt/miniconda3/" _p2)
            string(FIND "${Protobuf_LIBRARY_RELEASE}" "/miniforge" _p3)
            if(NOT _p1 EQUAL -1 OR NOT _p2 EQUAL -1 OR NOT _p3 EQUAL -1)
                unset(Protobuf_DIR CACHE)
                unset(Protobuf_LIBRARY_RELEASE CACHE)
                unset(Protobuf_LIBRARY_DEBUG CACHE)
                unset(Protobuf_LITE_LIBRARY_RELEASE CACHE)
                unset(Protobuf_LITE_LIBRARY_DEBUG CACHE)
                unset(Protobuf_INCLUDE_DIR CACHE)
                unset(Protobuf_PROTOC_EXECUTABLE CACHE)
                unset(Protobuf_PROTOC_LIBRARY_RELEASE CACHE)
                unset(Protobuf_PROTOC_LIBRARY_DEBUG CACHE)
                unset(Protobuf_FOUND CACHE)
                message(STATUS "equipment_connection: cleared cached Protobuf paths pointing to Conda (arm64 host)")
            endif()
        endif()
    endif()
endif()

set(_MS_EC_PROTOBUF_CONFIG_DIR "")
if(APPLE AND EXISTS "/opt/homebrew/lib/cmake/protobuf/protobuf-config.cmake")
    set(_MS_EC_PROTOBUF_CONFIG_DIR "/opt/homebrew/lib/cmake/protobuf")
elseif(APPLE AND EXISTS "/usr/local/opt/protobuf/lib/cmake/protobuf/protobuf-config.cmake")
    set(_MS_EC_PROTOBUF_CONFIG_DIR "/usr/local/opt/protobuf/lib/cmake/protobuf")
endif()

if(NOT MS_EC_FORCE_CONDA_DEPS AND _MS_EC_PROTOBUF_CONFIG_DIR)
    find_package(Protobuf CONFIG PATHS "${_MS_EC_PROTOBUF_CONFIG_DIR}" NO_DEFAULT_PATH QUIET)
endif()
if(NOT Protobuf_FOUND)
    find_package(Protobuf QUIET)
endif()
if(Protobuf_FOUND AND NOT Protobuf_PROTOC_EXECUTABLE)
    if(TARGET protobuf::protoc)
        get_target_property(_MS_EC_PROTOC_LOC protobuf::protoc IMPORTED_LOCATION)
        if(_MS_EC_PROTOC_LOC)
            set(Protobuf_PROTOC_EXECUTABLE "${_MS_EC_PROTOC_LOC}")
        endif()
    endif()
endif()
if(Protobuf_FOUND AND NOT Protobuf_PROTOC_EXECUTABLE)
    find_program(Protobuf_PROTOC_EXECUTABLE NAMES protoc HINTS /opt/homebrew/bin /usr/local/opt/protobuf/bin /usr/local/bin)
endif()

find_package(OpenSSL QUIET)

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
        # 获取二进制文件的实际架构
        execute_process(COMMAND lipo -archs "${_bin_path}"
                        OUTPUT_VARIABLE _archs
                        ERROR_QUIET
                        OUTPUT_STRIP_TRAILING_WHITESPACE)

        # 如果 CMAKE_OSX_ARCHITECTURES 为空，获取系统当前架构 (M1 为 arm64)
        set(_target_archs "${CMAKE_OSX_ARCHITECTURES}")
        if(NOT _target_archs)
            execute_process(COMMAND uname -m OUTPUT_VARIABLE _host_arch OUTPUT_STRIP_TRAILING_WHITESPACE)
            if(_host_arch STREQUAL "arm64")
                set(_target_archs "arm64")
            else()
                set(_target_archs "x86_64")
            endif()
        endif()
        # 检查二进制是否包含目标架构
        list(GET _target_archs 0 _first_arch)
        string(FIND "${_archs}" "${_first_arch}" _idx)
        if(_idx EQUAL -1)
            set(_ok FALSE)
        endif()
    endif()
    set(${_out_var} "${_ok}" PARENT_SCOPE)
endfunction()

# Abseil：与 libprotobuf 安装前缀一致。若 Qt Creator maintenance_tool_provider / 其他子目录已
# find_package(absl)，则禁止再次加载，否则会报错：
# abslTargets.cmake — Some (but not all) targets in this export set were already defined.
if(NOT TARGET absl::base)
    if(Protobuf_FOUND AND TARGET protobuf::libprotobuf)
        ms_get_imported_location(protobuf::libprotobuf _ms_pb_loc_for_absl)
        if(_ms_pb_loc_for_absl MATCHES "^/opt/homebrew/")
            set(absl_DIR "/opt/homebrew/lib/cmake/absl" CACHE PATH "absl config path" FORCE)
        elseif(_ms_pb_loc_for_absl MATCHES "^/opt/anaconda3/")
            set(absl_DIR "/opt/anaconda3/lib/cmake/absl" CACHE PATH "absl config path" FORCE)
        endif()
    endif()
    find_package(absl CONFIG QUIET)
endif()

# qt_add_qml_module registers metatypes at configure time; AUTOMOC must be on before that.
set(CMAKE_AUTOMOC ON)

if(NOT TARGET qt-base-core)
    message(FATAL_ERROR "equipment_connection: qt-base-core not found; add src/platform before instruments")
endif()

# CAN 实现单独做成共享库：设备插件 DLL 仅链接 equipment_connection 时拿不到 qt_add_qml_module
# 拆分后的 C++ 符号（MinGW 下 undefined reference）。插件与 QML 模块共用本 DLL，单例也唯一。
add_library(equipment_can SHARED
    src/can/CANFrame.cpp
    src/can/CANFrame.h
    src/can/ICANBackend.h
    src/can/CANTcpBackend.cpp
    src/can/CANTcpBackend.h
    src/can/CANManager.cpp
    src/can/CANManager.h
)
set_target_properties(equipment_can PROPERTIES
    AUTOMOC ON
    OUTPUT_NAME "equipment_can"
    WINDOWS_EXPORT_ALL_SYMBOLS ON
)
if(MINGW)
    set_target_properties(equipment_can PROPERTIES PREFIX "")
endif()
target_link_libraries(equipment_can PUBLIC Qt6::Core Qt6::Network)
target_include_directories(equipment_can PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/src
)

qt_add_qml_module(equipment_connection
    URI Ms.EquipmentConnection
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/Ms/EquipmentConnection"
    SOURCES
        src/Plugin.cpp
        src/Plugin.h
        src/TelemetryCatalog.cpp
        src/TelemetryCatalog.h
        src/EquipmentPluginLoader.cpp
        src/EquipmentPluginLoader.h
        src/EquipmentModuleModel.cpp
        src/EquipmentModuleModel.h
        src/IEquipmentPlugin.h
        src/architecture/ITransport.h
        src/architecture/IProtocolCodec.h
        src/architecture/IDeviceService.h
        src/architecture/IDataPipeline.h
        src/architecture/PassThroughProtocolCodec.cpp
        src/architecture/PassThroughProtocolCodec.h
        src/architecture/CanManagerTransport.cpp
        src/architecture/CanManagerTransport.h
        src/architecture/EquipmentRuntimeFactory.cpp
        src/architecture/EquipmentRuntimeFactory.h
        src/db/DatabaseConnectionConfig.h
        src/db/DatabaseBackendFactory.cpp
        src/db/DatabaseBackendFactory.h
        src/db/EcDeviceDatabase.cpp
        src/db/EcDeviceDatabase.h
        src/db/backends/IDatabaseBackend.h
        src/db/backends/SqliteDatabaseBackend.cpp
        src/db/backends/SqliteDatabaseBackend.h
    QML_FILES
        qml/MainView.qml
        qml/ChildWindow.qml
)

target_link_libraries(equipment_connection PUBLIC equipment_can PRIVATE
    qt-base-core
    Qt6::Core Qt6::Network Qt6::Gui Qt6::Qml Qt6::Quick Qt6::QuickControls2 Qt6::Sql
)

target_sources(equipment_connection PRIVATE
    "${CMAKE_SOURCE_DIR}/src/platform/qt-daemon/config/DaemonIdentityLoader.cpp"
)
target_include_directories(equipment_connection PRIVATE
    "${CMAKE_SOURCE_DIR}/src/platform/qt-daemon/config"
)

set(WS_PROTO_SRC_DIR "${CMAKE_SOURCE_DIR}/workstation/Application/workstation/protobuf")
set(WS_PROTO_GEN_DIR "${CMAKE_CURRENT_BINARY_DIR}/generated/workstation_proto")
set(WS_PROTO_FILE "${WS_PROTO_SRC_DIR}/workstation_.proto")
set(WS_PROTO_GEN_H "${WS_PROTO_GEN_DIR}/workstation_.pb.h")
set(WS_PROTO_GEN_CC "${WS_PROTO_GEN_DIR}/workstation_.pb.cc")

set(MS_PROTOBUF_USABLE FALSE)
if(Protobuf_FOUND AND TARGET protobuf::libprotobuf)
    # 删掉对 /opt/homebrew/ 的硬编码判断，直接进行下面的检测
    ms_get_imported_location(protobuf::libprotobuf MS_PROTOBUF_LIB_PATH)
    if(MS_PROTOBUF_LIB_PATH)
        ms_is_binary_arch_compatible("${MS_PROTOBUF_LIB_PATH}" MS_PROTOBUF_ARCH_OK)
        if(MS_PROTOBUF_ARCH_OK)
            set(MS_PROTOBUF_USABLE TRUE)
        else()
            message(WARNING
                "equipment_connection: protobuf lib arch mismatch: ${MS_PROTOBUF_LIB_PATH}. "
                "Use Homebrew protobuf on arm64 or clear CMake cache; see protobuf disabled warning below.")
        endif()
    endif()
endif()

if(MS_PROTOBUF_USABLE AND EXISTS "${WS_PROTO_FILE}" AND Protobuf_PROTOC_EXECUTABLE)
    add_custom_command(
        OUTPUT "${WS_PROTO_GEN_H}" "${WS_PROTO_GEN_CC}"
        COMMAND ${CMAKE_COMMAND} -E make_directory "${WS_PROTO_GEN_DIR}"
        COMMAND "${Protobuf_PROTOC_EXECUTABLE}"
                --proto_path="${WS_PROTO_SRC_DIR}"
                --cpp_out="${WS_PROTO_GEN_DIR}"
                "${WS_PROTO_FILE}"
        DEPENDS "${WS_PROTO_FILE}"
        COMMENT "Generate workstation protobuf C++ using local protoc"
    )

    add_library(workstation_proto STATIC
        "${WS_PROTO_GEN_CC}"
        "${WS_PROTO_GEN_H}"
    )
    target_include_directories(workstation_proto PUBLIC "${WS_PROTO_GEN_DIR}")
    # 只链接 protobuf::libprotobuf：其 INTERFACE 会带上与 libprotobuf 同源的 absl（如 Homebrew arm64）。
    # 切勿再 foreach 追加 absl::* —— 若工程中先解析到 Conda 的 absl 目标，会与 arm64 目标混链 x86_64 的 .dylib，
    # 链接器忽略错误架构后产生 absl::lts_* 未定义符号。
    target_link_libraries(workstation_proto PUBLIC protobuf::libprotobuf)

    # 兜底：即便某些缓存/接口把 conda( x86_64 ) 的 absl::targets 带进来，
    # 我们仍显式补齐 Homebrew(arm64) 的 absl 库，避免 Undefined symbols for architecture arm64。
    if(APPLE AND NOT MS_EC_FORCE_CONDA_DEPS)
        if(EXISTS "/opt/homebrew/lib")
            file(GLOB _ms_homebrew_absl_libs
                "/opt/homebrew/lib/libabsl_*.dylib"
                "/opt/homebrew/lib/libabsl_*.a"
            )
            file(GLOB _ms_homebrew_utf8_libs
                "/opt/homebrew/lib/libutf8_validity.*"
            )
            if(_ms_homebrew_absl_libs)
                target_link_libraries(workstation_proto PUBLIC ${_ms_homebrew_absl_libs} ${_ms_homebrew_utf8_libs})
            endif()
        endif()
    endif()

    target_sources(equipment_connection PRIVATE
        src/workstation/WorkstationProtocolClient.cpp
        src/workstation/WorkstationProtocolClient.h
        src/workstation/WorkstationService.cpp
        src/workstation/WorkstationService.h
    )
    target_link_libraries(equipment_connection PRIVATE workstation_proto)
    target_include_directories(equipment_connection PRIVATE "${WS_PROTO_GEN_DIR}")
    target_compile_definitions(equipment_connection PRIVATE MS_EC_WORKSTATION_PROTO_ENABLED=1)
else()
    message(WARNING
        "equipment_connection: protobuf disabled (Protobuf/protoc not found, workstation_.proto missing, or arch mismatch). "
        "On macOS arm64: delete build/CMakeCache.txt or configure with -DCMAKE_IGNORE_PREFIX_PATH=/opt/anaconda3 "
        "and -DCMAKE_PREFIX_PATH=/opt/homebrew; optional package: brew install protobuf openssl@3")
endif()

set(MS_OPENSSL_USABLE FALSE)
if(OpenSSL_FOUND AND TARGET OpenSSL::Crypto)
    # 1. 获取库的实际路径
    ms_get_imported_location(OpenSSL::Crypto MS_OPENSSL_LIB_PATH)

    if(MS_OPENSSL_LIB_PATH)
        # 2. 使用我们之前优化过的函数检查架构兼容性
        ms_is_binary_arch_compatible("${MS_OPENSSL_LIB_PATH}" MS_OPENSSL_ARCH_OK)

        if(MS_OPENSSL_ARCH_OK)
            set(MS_OPENSSL_USABLE TRUE)
        else()
            message(WARNING "equipment_connection: OpenSSL arch mismatch: ${MS_OPENSSL_LIB_PATH}")
        endif()
    endif()
endif()

if(MS_OPENSSL_USABLE)
    target_link_libraries(equipment_connection PRIVATE OpenSSL::Crypto)
    target_compile_definitions(equipment_connection PRIVATE MS_EC_HAS_OPENSSL=1)
else()
    message(WARNING "equipment_connection: OpenSSL not usable, workstation AES encryption is disabled")
endif()

# 无真机协议自测：Protobuf + OpenSSL 均可用时构建
if(MS_PROTOBUF_USABLE AND MS_OPENSSL_USABLE AND TARGET workstation_proto)
    add_executable(ec_workstation_selftest
        tests/ec_workstation_selftest.cpp
        src/workstation/WorkstationProtocolClient.cpp
    )
    set_target_properties(ec_workstation_selftest PROPERTIES
        AUTOMOC ON
        RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
    )
    target_include_directories(ec_workstation_selftest PRIVATE
        ${CMAKE_CURRENT_SOURCE_DIR}/src
        "${WS_PROTO_GEN_DIR}"
    )
    target_link_libraries(ec_workstation_selftest PRIVATE
        Qt6::Core
        workstation_proto
        OpenSSL::Crypto
    )
    target_compile_definitions(ec_workstation_selftest PRIVATE
        MS_EC_WORKSTATION_PROTO_ENABLED=1
        MS_EC_HAS_OPENSSL=1
    )
    add_test(NAME ec_workstation_selftest COMMAND ec_workstation_selftest)
endif()

target_include_directories(equipment_connection PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/src
)

set_target_properties(equipment_connection PROPERTIES
    OUTPUT_NAME "equipment_connection"
    AUTOMOC ON
    WINDOWS_EXPORT_ALL_SYMBOLS ON
)

# 必须挂在 equipment_connectionplugin 上：主目标 equipment_connection 先链接时
# equipment_connectionplugin.dll 尚未生成，copy_directory 会把不含插件的目录拷到 bin，导致 loadFromModule 找不到模块。
add_custom_command(TARGET equipment_connectionplugin POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E make_directory "${CMAKE_BINARY_DIR}/bin/config"
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
        ${CMAKE_CURRENT_SOURCE_DIR}/config/equipment.json
        "${CMAKE_BINARY_DIR}/bin/config/equipment.json"
    COMMAND ${CMAKE_COMMAND} -E copy_directory
        "${CMAKE_CURRENT_BINARY_DIR}/Ms"
        "${CMAKE_BINARY_DIR}/bin/Ms"
    COMMAND ${CMAKE_COMMAND}
        -DMODULE_DIR="${CMAKE_BINARY_DIR}/bin/Ms/EquipmentConnection"
        -P "${CMAKE_SOURCE_DIR}/cmake/fix_ms_qml_module_prefer.cmake"
    COMMENT "Copy equipment config and Ms QML tree to bin"
)
