cmake_minimum_required(VERSION 3.21)
project(ec-host LANGUAGES CXX)

option(MS_EC_FORCE_CONDA_DEPS "Force /opt/anaconda3 dependency roots" OFF)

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

# 运行时产物（Windows 下 .exe / .dll，Unix 下部分共享库）统一到 build 根下的 bin/，便于 host-daemon 单目录启动。
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")
# 静态库与导入库放到 lib/，避免与运行时 DLL 混放
set(CMAKE_ARCHIVE_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/lib")

find_package(Qt6 6.5 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2 Svg)
find_package(Qt6 6.5 QUIET COMPONENTS LinguistTools)

# Qt 6.5+ CMake policies: silence QTP0001/QTP0004 dev warnings for all qt_add_qml_module calls.
if(COMMAND qt_policy)
    qt_policy(SET QTP0001 NEW)
    qt_policy(SET QTP0004 NEW)
endif()

# ============================================
# qt_commons（与本仓库同根的 qt_commons/ 子目录）
# ============================================
add_subdirectory(qt_commons/qt-log)
add_subdirectory(qt_commons/qt-base)
add_subdirectory(qt_commons/qt-daemon)
add_subdirectory(qt_commons/qt-license-client)
add_subdirectory(qt_commons/qt-algorithms)

# 仪器设备
add_subdirectory(instruments/equipment_connection)

# 方法
add_subdirectory(methods/method_management)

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
        "${CMAKE_SOURCE_DIR}/qt_commons/qt-base/**/*.qml"
        "${CMAKE_SOURCE_DIR}/qt_commons/qt-daemon/**/*.qml"
        "${CMAKE_SOURCE_DIR}/instruments/**/*.qml"
        "${CMAKE_SOURCE_DIR}/methods/**/*.qml"
        "${CMAKE_SOURCE_DIR}/acquire/**/*.qml"
        "${CMAKE_SOURCE_DIR}/dataprocess/**/*.qml"
        "${CMAKE_SOURCE_DIR}/projects/**/*.qml"
        "${CMAKE_SOURCE_DIR}/report/**/*.qml"
    )
    file(GLOB_RECURSE MS_TR_CPP CONFIGURE_DEPENDS
        "${CMAKE_SOURCE_DIR}/qt_commons/qt-base/**/*.cpp"
        "${CMAKE_SOURCE_DIR}/qt_commons/qt-daemon/**/*.cpp"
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
# data 子进程启动时 loadFromModule(MsQa|MsQaMainPage)，需 bin/MsQa 与插件已部署
if(TARGET daemon AND TARGET ms-qualitativeplugin)
    add_dependencies(daemon ms-qualitativeplugin)
endif()
