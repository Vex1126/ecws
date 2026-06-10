cmake_minimum_required(VERSION 3.21)

project(experiments_seq LANGUAGES CXX)



set(CMAKE_CXX_STANDARD 17)

set(CMAKE_CXX_STANDARD_REQUIRED ON)



find_package(Qt6 6.5 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2 Svg)



add_library(experiments_seq SHARED

    cpp/Plugin.cpp

    cpp/Plugin.h

    cpp/ExperimentSequenceStore.cpp

    cpp/ExperimentSequenceStore.h

)



target_link_libraries(experiments_seq PRIVATE

    Qt6::Core

    Qt6::Gui

    Qt6::Qml

    Qt6::Quick

    Qt6::QuickControls2

    Qt6::Svg

)



target_include_directories(experiments_seq PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/cpp)

set_target_properties(experiments_seq PROPERTIES AUTOMOC ON AUTORCC ON AUTOUIC ON)

set_property(TARGET experiments_seq PROPERTY AUTOMOC_COMPILER_PREDEFINES OFF)



qt_add_qml_module(experiments_seq

    URI Ms.ExperimentsSeq

    VERSION 1.0

    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin/Ms/ExperimentsSeq"

    SOURCES

        cpp/ExperimentSequenceStore.h

        cpp/ExperimentSequenceStore.cpp

    QML_FILES

        qml/MainView.qml

        qml/components/EsInfoTip.qml

        qml/components/EsChannelGrid.qml

        qml/components/EsSequenceListPanel.qml

        qml/components/EsStepRow.qml

        qml/components/EsCreateSequenceDialog.qml

        qml/components/EsAddStepDialog.qml

        qml/components/EsEditStepDialog.qml

        qml/components/EsParametersDialog.qml

)



if(TARGET experiments_seqplugin)

    set_property(TARGET experiments_seqplugin PROPERTY AUTOMOC_COMPILER_PREDEFINES OFF)

    add_custom_command(TARGET experiments_seqplugin POST_BUILD

        COMMAND ${CMAKE_COMMAND} -E copy_if_different

            "$<TARGET_FILE:experiments_seq>"

            "${CMAKE_BINARY_DIR}/bin/Ms/ExperimentsSeq/$<TARGET_FILE_NAME:experiments_seq>"

        COMMENT "Copy libexperiments_seq next to experiments_seqplugin.dll"

    )

endif()
