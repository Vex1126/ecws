cmake_minimum_required(VERSION 3.21)
project(realtime_monitor LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.5 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2 Svg)

add_library(realtime_monitor SHARED
    cpp/Plugin.cpp
    cpp/Plugin.h
    cpp/RealtimeMonitorStore.cpp
    cpp/RealtimeMonitorStore.h
)

target_link_libraries(realtime_monitor PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::Svg
)

target_include_directories(realtime_monitor PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/cpp)
set_target_properties(realtime_monitor PROPERTIES AUTOMOC ON AUTORCC ON AUTOUIC ON)
set_property(TARGET realtime_monitor PROPERTY AUTOMOC_COMPILER_PREDEFINES OFF)

qt_add_qml_module(realtime_monitor
    URI Ms.RealtimeMonitor
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin/Ms/RealtimeMonitor"
    SOURCES
        cpp/RealtimeMonitorStore.h
        cpp/RealtimeMonitorStore.cpp
    QML_FILES
        qml/MainView.qml
        qml/components/RmToggleSwitch.qml
        qml/components/RmChartSettingsPanel.qml
        qml/components/RmParamPanel.qml
        qml/components/RmLineChart.qml
        qml/components/RmStepListItem.qml
)

if(TARGET realtime_monitorplugin)
    set_property(TARGET realtime_monitorplugin PROPERTY AUTOMOC_COMPILER_PREDEFINES OFF)
    add_custom_command(TARGET realtime_monitorplugin POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E copy_if_different
            "$<TARGET_FILE:realtime_monitor>"
            "${CMAKE_BINARY_DIR}/bin/Ms/RealtimeMonitor/$<TARGET_FILE_NAME:realtime_monitor>"
        COMMENT "Copy librealtime_monitor next to realtime_monitorplugin.dll"
    )
endif()
