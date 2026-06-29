cmake_minimum_required(VERSION 3.21)
project(ec-host LANGUAGES CXX)

option(MS_EC_FORCE_CONDA_DEPS "Force /opt/anaconda3 dependency roots" OFF)
option(MS_EC_ENABLE_LICENSE_CLIENT "Build qt-license-client module" ON)
option(MS_EC_USE_BENTCHTOP_PACKAGES
    "Link platform layer against installed BentchtopCore/BentchtopPlatform (see .local.env.example)"
    ON)

# 在 Apple arm64 上构建时，优先使用 Homebrew 的 arm64 依赖；屏蔽 conda 的 x86_64 libs
# 避免 protobuf/absl 的 INTERFACE 依赖污染，最终出现 Undefined symbols for architecture arm64。
if(APPLE AND NOT MS_EC_FORCE_CONDA_DEPS)
    list(APPEND CMAKE_IGNORE_PREFIX_PATH
        "/opt/anaconda3"
        "/opt/miniconda3"
        "/opt/miniforge"
        "/opt/conda")
endif()

enable_testing()

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

if(NOT EC_HOST_DAEMON_EXE_NAME)
    set(EC_HOST_DAEMON_EXE_NAME "ecws-daemon" CACHE STRING "Daemon executable base name (without .exe)")
endif()

# 运行时产物（Windows 下 .exe / .dll，Unix 下部分共享库）统一到 build 根下的 bin/，便于 ecws-daemon 单目录启动。
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")
# 静态库与导入库放到 lib/，避免与运行时 DLL 混放
set(CMAKE_ARCHIVE_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/lib")

if(WIN32)
    include("${CMAKE_SOURCE_DIR}/cmake/WindowsAppIcon.cmake")
endif()

find_package(Qt6 6.5 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2 Svg)
find_package(Qt6 6.5 QUIET COMPONENTS LinguistTools)

# Qt 6.5+ CMake policies: silence QTP0001/QTP0004 dev warnings for all qt_add_qml_module calls.
if(COMMAND qt_policy)
    qt_policy(SET QTP0001 NEW)
    # QTP0004 is introduced in newer Qt6; guard it so Qt 6.5.x can configure.
    if(Qt6Core_VERSION VERSION_GREATER_EQUAL "6.8.0")
        qt_policy(SET QTP0004 NEW)
    endif()
endif()

# PDFium (embedded help PDF): local-first logic in third_party/cmake/FetchPdfium.cmake
set(PDFIUM_ROOT "" CACHE PATH "Optional: PDFium tree root containing PDFiumConfig.cmake")
set(EC_HOST_PDFIUM_LOCAL_DIR "" CACHE PATH "Optional: local PDFium tree containing PDFiumConfig.cmake")
option(EC_HOST_USE_PDFIUM "Try to find/download and link PDFium for help PDF" ON)
option(EC_HOST_REQUIRE_PDFIUM "Fail configure when EC_HOST_USE_PDFIUM=ON but PDFium is not found" OFF)
set(INESA_APP_USE_PDFIUM ${EC_HOST_USE_PDFIUM})
set(INESA_APP_PDFIUM_LOCAL_DIR "${EC_HOST_PDFIUM_LOCAL_DIR}")
set(INESA_APP_REQUIRE_PDFIUM ${EC_HOST_REQUIRE_PDFIUM})

add_subdirectory(third_party)

if(EC_HOST_REQUIRE_PDFIUM AND EC_HOST_USE_PDFIUM AND NOT EC_HOST_HAVE_PDFIUM)
    message(FATAL_ERROR
        "EC_HOST_REQUIRE_PDFIUM=ON but PDFium was not found. "
        "Set PDFIUM_ROOT, EC_HOST_PDFIUM_LOCAL_DIR, or disable EC_HOST_USE_PDFIUM.")
endif()

if(EC_HOST_HAVE_PDFIUM)
    message(STATUS "PDFium: EC_HOST_HAVE_PDFIUM=ON (help PDF viewer enabled)")
else()
    message(STATUS "PDFium: EC_HOST_HAVE_PDFIUM=OFF (help PDF placeholder only)")
endif()

# ============================================
# Platform layer (shell/daemon/QML compat; formerly qt_commons)
# Consumes BentchtopCore + BentchtopPlatform when MS_EC_USE_BENTCHTOP_PACKAGES=ON
# ============================================
add_subdirectory(src/platform)

# 仪器设备
add_subdirectory(instruments/equipment_connection)

# 方法
add_subdirectory(methods/method_management)

# EIS 拟合与仿真
add_subdirectory(src/modules/eis)

# 主项目 primary 入口（解耦 qtbase|Main，改为 Ms.PrimaryUI|MainView）
add_subdirectory(src/modules/global_setting)
add_subdirectory(src/modules/method_library)
add_subdirectory(src/modules/experiments_seq)
add_subdirectory(src/modules/realtime_monitor)
add_subdirectory(src/modules/primary_ui)

# 数据处理
add_subdirectory(dataprocess/data_processing)
add_subdirectory(dataprocess/data_analysis)
add_subdirectory(dataprocess/algorithm_management)

# 电化学工作站：控制 / 图形 / 数据处理（独立 DLL）
add_subdirectory(dataprocess/ec_control)
add_subdirectory(dataprocess/ec_graph)
add_subdirectory(dataprocess/ec_data_processing)

# 报告
add_subdirectory(report/report_generation)

# 可选：cmake --build . --target ms-lupdate — 从源码更新 translations/*.ts
if(TARGET Qt6::lupdate)
    file(GLOB_RECURSE MS_TR_QML CONFIGURE_DEPENDS
        "${CMAKE_SOURCE_DIR}/src/platform/qt-base/**/*.qml"
        "${CMAKE_SOURCE_DIR}/src/platform/qt-daemon/**/*.qml"
        "${CMAKE_SOURCE_DIR}/instruments/**/*.qml"
        "${CMAKE_SOURCE_DIR}/methods/**/*.qml"
        "${CMAKE_SOURCE_DIR}/acquire/**/*.qml"
        "${CMAKE_SOURCE_DIR}/dataprocess/**/*.qml"
        "${CMAKE_SOURCE_DIR}/src/modules/**/*.qml"
        "${CMAKE_SOURCE_DIR}/projects/**/*.qml"
        "${CMAKE_SOURCE_DIR}/report/**/*.qml"
    )
    file(GLOB_RECURSE MS_TR_CPP CONFIGURE_DEPENDS
        "${CMAKE_SOURCE_DIR}/src/platform/qt-base/**/*.cpp"
        "${CMAKE_SOURCE_DIR}/src/platform/qt-daemon/**/*.cpp"
    )
    add_custom_target(ms-lupdate
        COMMAND Qt6::lupdate
            ${MS_TR_QML}
            ${MS_TR_CPP}
            -ts
            "${CMAKE_SOURCE_DIR}/translations/ms_zh_CN.ts"
            "${CMAKE_SOURCE_DIR}/translations/ms_en_US.ts"
        WORKING_DIRECTORY ${CMAKE_SOURCE_DIR}
        VERBATIM
        COMMAND_EXPAND_LISTS
        COMMENT "Run Qt lupdate on QML/C++ and refresh translation catalogs"
    )
endif()

# 仅构建 daemon 时也要先打出设备 QML 插件并部署到 bin/Ms，否则子进程报 No module "Ms.EquipmentConnection"
if(TARGET daemon AND TARGET equipment_connectionplugin)
    add_dependencies(daemon equipment_connectionplugin)
endif()
# primary 子进程加载 qtbase/Main.qml 时会 import 这些模块；仅构建 daemon 时也必须先构建并部署插件
if(TARGET daemon AND TARGET ec_controlplugin)
    add_dependencies(daemon ec_controlplugin)
endif()
if(TARGET daemon AND TARGET ec_graphplugin)
    add_dependencies(daemon ec_graphplugin)
endif()
if(TARGET daemon AND TARGET ec_data_processingplugin)
    add_dependencies(daemon ec_data_processingplugin)
endif()
if(TARGET daemon AND TARGET data_processingplugin)
    add_dependencies(daemon data_processingplugin)
endif()
if(TARGET primary_uiplugin AND TARGET data_processingplugin)
    add_dependencies(primary_uiplugin data_processingplugin)
endif()
if(TARGET daemon AND TARGET method_managementplugin)
    add_dependencies(daemon method_managementplugin)
endif()
if(TARGET daemon AND TARGET global_settingplugin)
    add_dependencies(daemon global_settingplugin)
endif()
if(TARGET daemon AND TARGET method_libraryplugin)
    add_dependencies(daemon method_libraryplugin)
endif()
if(TARGET daemon AND TARGET experiments_seqplugin)
    add_dependencies(daemon experiments_seqplugin)
endif()
if(TARGET daemon AND TARGET realtime_monitorplugin)
    add_dependencies(daemon realtime_monitorplugin)
endif()
if(TARGET daemon AND TARGET primary_uiplugin)
    add_dependencies(daemon primary_uiplugin)
endif()
if(TARGET daemon AND TARGET eisplugin)
    add_dependencies(daemon eisplugin)
endif()
# primary 子进程会 import QmlBenchtop；仅构建 daemon 时也要先构建并部署该 QML 模块
if(TARGET daemon AND TARGET qmlbenchtopplugin)
    add_dependencies(daemon qmlbenchtopplugin)
endif()

# ec-host 品牌配置：覆盖 qt-base 默认 config/brand-config.json（运行时 primary-host 从 bin/config 读取）
if(EXISTS "${CMAKE_SOURCE_DIR}/config/brand-config.json")
    add_custom_target(deploy_ec_brand_config ALL
        COMMAND ${CMAKE_COMMAND} -E make_directory "${CMAKE_BINARY_DIR}/bin/config"
        COMMAND ${CMAKE_COMMAND} -E copy_if_different
            "${CMAKE_SOURCE_DIR}/config/brand-config.json"
            "${CMAKE_BINARY_DIR}/bin/config/brand-config.json"
        COMMENT "Deploy ec-host brand-config.json to bin/config"
    )
    if(TARGET qt-base-core)
        add_dependencies(deploy_ec_brand_config qt-base-core)
    endif()
    if(TARGET daemon)
        add_dependencies(daemon deploy_ec_brand_config)
    endif()
endif()

if(WIN32)
    include("${CMAKE_SOURCE_DIR}/cmake/WindowsPackaging.cmake")
endif()
