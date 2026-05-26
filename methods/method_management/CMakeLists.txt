cmake_minimum_required(VERSION 3.21)
project(method_management LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.5 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2 Svg Sql)

add_library(method_management SHARED
    src/Plugin.cpp
    src/Plugin.h
    src/db/DatabaseConnectionConfig.h
    src/db/DatabaseBackendFactory.cpp
    src/db/DatabaseBackendFactory.h
    src/db/MethodManagementDatabase.cpp
    src/db/MethodManagementDatabase.h
    src/db/backends/IDatabaseBackend.h
    src/db/backends/SqliteDatabaseBackend.cpp
    src/db/backends/SqliteDatabaseBackend.h
)

target_link_libraries(method_management PRIVATE
    Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick Qt6::QuickControls2 Qt6::Svg Qt6::Sql
)
target_include_directories(method_management PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/src)
set_target_properties(method_management PROPERTIES AUTOMOC ON AUTORCC ON AUTOUIC ON)
# Windows + MinGW 环境下，gcc 前端预定义探测（moc_predefs.h）可能因工具链动态库加载失败而中断。
# 关闭该探测可避免 AutoMoc 在此阶段失败，不影响本模块正常 MOC 生成。
set_property(TARGET method_management PROPERTY AUTOMOC_COMPILER_PREDEFINES OFF)

qt_add_qml_module(method_management
    URI Ms.MethodManagement
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/Ms/MethodManagement"
    QML_FILES
        qml/MainView.qml
        qml/components/ModulePanel.qml
)

if(TARGET method_managementplugin)
    set_property(TARGET method_managementplugin PROPERTY AUTOMOC_COMPILER_PREDEFINES OFF)
endif()

add_custom_command(TARGET method_managementplugin POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy_directory
        "${CMAKE_CURRENT_BINARY_DIR}/Ms"
        "${CMAKE_BINARY_DIR}/bin/Ms"
    COMMENT "Copy MethodManagement QML module to bin/Ms"
)

