cmake_minimum_required(VERSION 3.21)
project(data_processing LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.5 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2 Svg)

add_library(data_processing SHARED
    src/DataProcessingAlgorithms.cpp
    src/DataProcessingService.cpp
    src/DataProcessingService.h
    src/Plugin.cpp
    src/Plugin.h
)

target_link_libraries(data_processing PRIVATE
    Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick Qt6::QuickControls2 Qt6::Svg
)
target_include_directories(data_processing PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/src)
set_target_properties(data_processing PROPERTIES AUTOMOC ON AUTORCC ON AUTOUIC ON)

set_source_files_properties(qml/components/DpTheme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)
set_source_files_properties(qml/components/DpMetrics.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)
set_source_files_properties(qml/components/DpTypography.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(data_processing
    URI Ms.DataProcessing
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin/Ms/DataProcessing"
    QML_FILES
        qml/MainView.qml
        qml/components/ModulePanel.qml
        qml/components/DpChartArea.qml
        qml/components/DpDialogField.qml
        qml/components/DpFileChoiceList.qml
        qml/components/DpInfoPanel.qml
        qml/components/DpKeyValueList.qml
        qml/components/DpLinePlot.qml
        qml/components/DpMetrics.qml
        qml/components/DpPageHeader.qml
        qml/components/DpProjectTree.qml
        qml/components/DpSettingsDialog.qml
        qml/components/DpTheme.qml
        qml/components/DpToolbar.qml
        qml/components/DpToast.qml
        qml/components/DpTypography.qml
)
