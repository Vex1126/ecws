cmake_minimum_required(VERSION 3.21)
project(global_setting LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.5 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2 Svg)

add_library(global_setting SHARED
    cpp/Plugin.cpp
    cpp/Plugin.h
    cpp/GlobalSettingStore.cpp
    cpp/GlobalSettingStore.h
)

target_link_libraries(global_setting PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::Svg
)

target_include_directories(global_setting PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/cpp)
set_target_properties(global_setting PROPERTIES AUTOMOC ON AUTORCC ON AUTOUIC ON)
set_property(TARGET global_setting PROPERTY AUTOMOC_COMPILER_PREDEFINES OFF)

set_source_files_properties(qml/shared/GsDialogTheme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(global_setting
    URI Ms.GlobalSetting
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin/Ms/GlobalSetting"
    SOURCES
        cpp/GlobalSettingStore.h
        cpp/GlobalSettingStore.cpp
    QML_FILES
        qml/MainView.qml
        qml/shared/GsDialogTheme.qml
        qml/shared/GsDialogFooter.qml
        qml/shared/GsInfoTip.qml
        qml/shared/GsOptionTile.qml
        qml/shared/GsSectionCard.qml
        qml/workspace/GsPageHeader.qml
        qml/workspace/GsActiveDeviceCard.qml
        qml/workspace/GsSettingsGrid.qml
        qml/workspace/GsUnsavedBanner.qml
        qml/dialogs/GsResetConfirmDialog.qml
)

if(TARGET global_settingplugin)
    set_property(TARGET global_settingplugin PROPERTY AUTOMOC_COMPILER_PREDEFINES OFF)
endif()
