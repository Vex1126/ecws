cmake_minimum_required(VERSION 3.21)
project(algorithm_management LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.5 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2 Svg)

add_library(algorithm_management SHARED
    src/Plugin.cpp
    src/Plugin.h
)

target_link_libraries(algorithm_management PRIVATE
    Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick Qt6::QuickControls2 Qt6::Svg
)
target_include_directories(algorithm_management PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/src)
set_target_properties(algorithm_management PROPERTIES AUTOMOC ON AUTORCC ON AUTOUIC ON)

qt_add_qml_module(algorithm_management
    URI Ms.AlgorithmManagement
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/Ms/AlgorithmManagement"
    QML_FILES
        qml/MainView.qml
        qml/components/ModulePanel.qml
)
