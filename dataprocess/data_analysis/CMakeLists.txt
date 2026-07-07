cmake_minimum_required(VERSION 3.21)
project(data_analysis LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.5 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2 Svg)

add_library(data_analysis SHARED
    src/Plugin.cpp
    src/Plugin.h
)

target_link_libraries(data_analysis PRIVATE
    Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick Qt6::QuickControls2 Qt6::Svg
)
target_include_directories(data_analysis PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/src)
set_target_properties(data_analysis PROPERTIES AUTOMOC ON AUTORCC ON AUTOUIC ON)

qt_add_qml_module(data_analysis
    URI ec.DataAnalysis
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/ec/DataAnalysis"
    QML_FILES
        qml/MainView.qml
        qml/components/ModulePanel.qml
)
