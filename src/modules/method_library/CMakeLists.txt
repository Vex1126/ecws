cmake_minimum_required(VERSION 3.21)
project(method_library LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.5 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2 Sql Svg)

add_library(method_library SHARED
    cpp/Plugin.cpp
    cpp/Plugin.h
    cpp/MethodJsonLogic.cpp
    cpp/MethodJsonLogic.h
    cpp/MethodLibraryDatabase.cpp
    cpp/MethodLibraryDatabase.h
    cpp/MethodLibraryStore.cpp
    cpp/MethodLibraryStore.h
)

target_link_libraries(method_library PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::Sql
    Qt6::Svg
)

target_include_directories(method_library PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/cpp)
set_target_properties(method_library PROPERTIES AUTOMOC ON AUTORCC ON AUTOUIC ON)
set_property(TARGET method_library PROPERTY AUTOMOC_COMPILER_PREDEFINES OFF)

file(GLOB METHOD_DIAGRAMS CONFIGURE_DEPENDS
    RELATIVE "${CMAKE_CURRENT_SOURCE_DIR}"
    "assets/diagrams/*.png")

set_source_files_properties(qml/shared/MlDialogTheme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(method_library
    URI ec.MethodLibrary
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin/ec/MethodLibrary"
    SOURCES
        cpp/MethodLibraryStore.h
        cpp/MethodLibraryStore.cpp
    QML_FILES
        qml/MainView.qml
        qml/shared/MlDialogTheme.qml
        qml/shared/MlDialogHeader.qml
        qml/shared/MlDialogFooter.qml
        qml/shared/MlDialogSeparator.qml
        qml/shared/MlInfoTip.qml
        qml/shared/MlTipsDialogPanel.qml
        qml/shared/MlTipsDialog.qml
        qml/workspace/MlStatCard.qml
        qml/workspace/MlCategoryChip.qml
        qml/workspace/MlMethodRow.qml
        qml/workspace/MlStarIcon.qml
        qml/workspace/MlIconButton.qml
        qml/workspace/MlFavoriteButton.qml
        qml/workspace/MlMethodDiagram.qml
        qml/dialogs/create/MlCreateMethodDialog.qml
        qml/dialogs/create/MlCreateMethodNameFields.qml
        qml/dialogs/create/MlCreateMethodTemplateGrid.qml
        qml/dialogs/create/MlCreateMethodSelectedSummary.qml
        qml/dialogs/editor/MlMethodEditorDialog.qml
        qml/dialogs/editor/MlEditorTabBar.qml
        qml/dialogs/editor/MlEditorTechnicalPanel.qml
        qml/dialogs/editor/MlEditorFilterPanel.qml
        qml/dialogs/editor/MlEditorFilterRow.qml
        qml/dialogs/editor/MlEditorAdvancedPanel.qml
        qml/dialogs/editor/MlEditorFooter.qml
    RESOURCES
        ${METHOD_DIAGRAMS}
)

if(TARGET method_libraryplugin)
    set_property(TARGET method_libraryplugin PROPERTY AUTOMOC_COMPILER_PREDEFINES OFF)
endif()

set(ML_DB_FILE "${CMAKE_BINARY_DIR}/bin/db/method_library.db")
set(ML_DB_SQL_FILES
    "${CMAKE_SOURCE_DIR}/db/tables.ddl.sql"
    "${CMAKE_SOURCE_DIR}/db/init_method_catalog.sql"
    "${CMAKE_SOURCE_DIR}/db/init_dml_cv.sql"
    "${CMAKE_SOURCE_DIR}/db/init.dml.sql"
    "${CMAKE_SOURCE_DIR}/db/init_dml_remaining_25.sql"
    "${CMAKE_SOURCE_DIR}/db/tools/build_method_library_db.py"
)
add_custom_command(
    OUTPUT "${ML_DB_FILE}"
    COMMAND ${CMAKE_COMMAND} -E make_directory "${CMAKE_BINARY_DIR}/bin/db"
    COMMAND python "${CMAKE_SOURCE_DIR}/db/tools/build_method_library_db.py" "${ML_DB_FILE}"
    DEPENDS ${ML_DB_SQL_FILES}
    COMMENT "Build method_library.db from SQL seeds"
    VERBATIM
)
add_custom_target(method_library_db DEPENDS "${ML_DB_FILE}")
if(TARGET method_library)
    add_dependencies(method_library method_library_db)
endif()
if(TARGET method_libraryplugin)
    add_dependencies(method_libraryplugin method_library_db)
endif()
if(TARGET daemon)
    add_dependencies(daemon method_library_db)
endif()
