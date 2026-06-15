cmake_minimum_required(VERSION 3.21)

project(experiments_seq LANGUAGES CXX)



set(CMAKE_CXX_STANDARD 17)

set(CMAKE_CXX_STANDARD_REQUIRED ON)



find_package(Qt6 6.5 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2 Sql Svg)



add_library(experiments_seq SHARED

    cpp/Plugin.cpp

    cpp/Plugin.h

    cpp/ExperimentSequenceDatabase.cpp

    cpp/ExperimentSequenceDatabase.h

    cpp/ExperimentSequenceStore.cpp

    cpp/ExperimentSequenceStore.h

)



target_link_libraries(experiments_seq PRIVATE

    Qt6::Core

    Qt6::Gui

    Qt6::Qml

    Qt6::Quick

    Qt6::QuickControls2

    Qt6::Sql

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

        cpp/ExperimentSequenceDatabase.h

        cpp/ExperimentSequenceDatabase.cpp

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

        qml/components/EsAddStepSpecialSection.qml

        qml/components/EsEditStepDialog.qml

        qml/components/EsEditStepSpecialMethodPanel.qml

        qml/components/EsParametersDialog.qml

)



set(ES_DB_FILE "${CMAKE_BINARY_DIR}/bin/db/experiments_seq.db")
set(ES_DB_SQL_FILES
    "${CMAKE_SOURCE_DIR}/db/experiment_sequence.ddl.sql"
    "${CMAKE_SOURCE_DIR}/db/init_experiment_sequence_dml.sql"
    "${CMAKE_SOURCE_DIR}/db/tools/build_experiments_seq_db.py"
)
add_custom_command(
    OUTPUT "${ES_DB_FILE}"
    COMMAND ${CMAKE_COMMAND} -E make_directory "${CMAKE_BINARY_DIR}/bin/db"
    COMMAND python "${CMAKE_SOURCE_DIR}/db/tools/build_experiments_seq_db.py" "${ES_DB_FILE}"
    DEPENDS ${ES_DB_SQL_FILES}
    COMMENT "Build experiments_seq.db from SQL seeds"
    VERBATIM
)
add_custom_target(experiments_seq_db DEPENDS "${ES_DB_FILE}")
if(TARGET experiments_seq)
    add_dependencies(experiments_seq experiments_seq_db)
endif()



if(TARGET experiments_seqplugin)

    set_property(TARGET experiments_seqplugin PROPERTY AUTOMOC_COMPILER_PREDEFINES OFF)

    add_dependencies(experiments_seqplugin experiments_seq_db)

    if(TARGET method_libraryplugin)
        add_dependencies(experiments_seqplugin method_libraryplugin)
    endif()

    add_custom_command(TARGET experiments_seqplugin POST_BUILD

        COMMAND ${CMAKE_COMMAND} -E copy_if_different

            "$<TARGET_FILE:experiments_seq>"

            "${CMAKE_BINARY_DIR}/bin/Ms/ExperimentsSeq/$<TARGET_FILE_NAME:experiments_seq>"

        COMMENT "Copy libexperiments_seq next to experiments_seqplugin.dll"

    )

endif()
