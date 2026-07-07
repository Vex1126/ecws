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
    cpp/ExperimentSequenceDefaults.cpp
    cpp/ExperimentSequenceRuntime.cpp
    cpp/ExperimentSequenceOperations.cpp
    cpp/ExperimentSequenceIo.cpp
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

set_source_files_properties(qml/shared/EsDialogTheme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(experiments_seq
    URI ec.ExperimentsSeq
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin/ec/ExperimentsSeq"
    SOURCES
        cpp/ExperimentSequenceDatabase.h
        cpp/ExperimentSequenceDatabase.cpp
        cpp/ExperimentSequenceStore.h
        cpp/ExperimentSequenceStore.cpp
        cpp/ExperimentSequenceDefaults.cpp
        cpp/ExperimentSequenceRuntime.cpp
        cpp/ExperimentSequenceOperations.cpp
        cpp/ExperimentSequenceIo.cpp
    QML_FILES
        qml/MainView.qml
        qml/shared/EsDialogTheme.qml
        qml/shared/EsDialogHeader.qml
        qml/shared/EsDialogFooter.qml
        qml/shared/EsDialogSeparator.qml
        qml/shared/EsFormNumField.qml
        qml/shared/EsFormSectionCard.qml
        qml/shared/EsFormHintLabel.qml
        qml/shared/EsFormCompactRadio.qml
        qml/shared/EsFormCompactCheckBox.qml
        qml/shared/EsFormSelectField.qml
        qml/shared/EsInfoTip.qml
        qml/workspace/EsChannelGrid.qml
        qml/workspace/EsMainViewHeader.qml
        qml/workspace/EsMainViewContent.qml
        qml/workspace/EsSequenceDetailPanel.qml
        qml/workspace/EsSequenceDetailHeader.qml
        qml/workspace/EsSequenceStepList.qml
        qml/workspace/EsSequenceActionBar.qml
        qml/workspace/EsSequenceListPanel.qml
        qml/workspace/EsStepRow.qml
        qml/dialogs/create/EsCreateSequenceDialog.qml
        qml/dialogs/create/EsCreateSequenceNameField.qml
        qml/dialogs/create/EsCreateSequenceModeCards.qml
        qml/dialogs/create/EsCreateSequenceCopyList.qml
        qml/dialogs/export/EsExportSequenceDialog.qml
        qml/dialogs/addStep/EsAddStepDialog.qml
        qml/dialogs/addStep/EsAddStepModuleGrid.qml
        qml/dialogs/addStep/EsAddStepMethodLibrarySection.qml
        qml/dialogs/addStep/EsAddStepSpecialSection.qml
        qml/dialogs/addStep/EsAddStepSpecialSections.qml
        qml/dialogs/editStep/EsEditStepDialog.qml
        qml/dialogs/editStep/EsEditWaitPanel.qml
        qml/dialogs/editStep/EsEditLoopPanel.qml
        qml/dialogs/editStep/EsEditPausePanel.qml
        qml/dialogs/editStep/EsEditTiToPanel.qml
        qml/dialogs/editStep/EsEditStepFunctionPanel.qml
        qml/dialogs/editStep/EsEditMethodPlaceholderPanel.qml
        qml/dialogs/editStep/EsEditStepSpecialMethodPanel.qml
        qml/dialogs/editStep/special/EsSpecialMethodPre001Panel.qml
        qml/dialogs/editStep/special/EsSpecialMethodPre002Panel.qml
        qml/dialogs/editStep/special/EsSpecialMethodEle001Panel.qml
        qml/dialogs/editStep/special/EsSpecialMethodPer001Panel.qml
        qml/dialogs/parameters/EsParametersDialog.qml
        qml/dialogs/parameters/EsParametersSectionBlock.qml
        qml/dialogs/parameters/EsParametersInnerCard.qml
        qml/dialogs/parameters/EsParametersElectrodeSection.qml
        qml/dialogs/parameters/EsParametersAdvancedSection.qml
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
            "${CMAKE_BINARY_DIR}/bin/ec/ExperimentsSeq/$<TARGET_FILE_NAME:experiments_seq>"
        COMMENT "Copy libexperiments_seq next to experiments_seqplugin.dll"
    )
endif()
