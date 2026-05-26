cmake_minimum_required(VERSION 3.21)
project(primary_ui LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.5 REQUIRED COMPONENTS Core Qml Quick)

add_library(primary_ui SHARED
    src/Plugin.cpp
    src/Plugin.h
)

target_link_libraries(primary_ui PRIVATE
    Qt6::Core
    Qt6::Qml
    Qt6::Quick
)

target_include_directories(primary_ui PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/src)
set_target_properties(primary_ui PROPERTIES AUTOMOC ON AUTORCC ON AUTOUIC ON)

qt_add_qml_module(primary_ui
    URI Ms.PrimaryUI
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin/Ms/PrimaryUI"
    QML_FILES
        qml/MainView.qml
)

