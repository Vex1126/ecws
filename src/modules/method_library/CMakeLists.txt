cmake_minimum_required(VERSION 3.21)
project(method_library LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.5 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2 Svg)

add_library(method_library SHARED
    cpp/Plugin.cpp
    cpp/Plugin.h
    cpp/MethodLibraryStore.cpp
    cpp/MethodLibraryStore.h
)

target_link_libraries(method_library PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::Svg
)

target_include_directories(method_library PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/cpp)
set_target_properties(method_library PROPERTIES AUTOMOC ON AUTORCC ON AUTOUIC ON)
set_property(TARGET method_library PROPERTY AUTOMOC_COMPILER_PREDEFINES OFF)

qt_add_qml_module(method_library
    URI Ms.MethodLibrary
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin/Ms/MethodLibrary"
    SOURCES
        cpp/MethodLibraryStore.h
        cpp/MethodLibraryStore.cpp
    QML_FILES
        qml/MainView.qml
        qml/components/MlStatCard.qml
        qml/components/MlCategoryChip.qml
        qml/components/MlMethodRow.qml
        qml/components/MlStarIcon.qml
        qml/components/MlIconButton.qml
        qml/components/MlFavoriteButton.qml
        qml/components/MlCreateMethodDialog.qml
        qml/components/MlMethodEditorDialog.qml
)

if(TARGET method_libraryplugin)
    set_property(TARGET method_libraryplugin PROPERTY AUTOMOC_COMPILER_PREDEFINES OFF)
endif()
