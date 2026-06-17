cmake_minimum_required(VERSION 3.21)
project(eis LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.5 REQUIRED COMPONENTS Core Qml Quick QuickDialogs2 Concurrent)

option(MS_EIS_USE_CERES "Use Ceres Solver for CNLS circuit fitting" ON)
option(MS_EIS_FORCE_CPP_IMPEDANCE "Circuit editor preview uses C++ Z(ω) only (no pyimpspec)" OFF)
set(_MS_EIS_PACKAGE_PYIMPSPEC_BRIDGE_DEFAULT ON)
if(CMAKE_BUILD_TYPE STREQUAL "Release" OR CMAKE_BUILD_TYPE STREQUAL "RelWithDebInfo"
   OR CMAKE_BUILD_TYPE STREQUAL "MinSizeRel")
    set(_MS_EIS_PACKAGE_PYIMPSPEC_BRIDGE_DEFAULT OFF)
endif()
option(MS_EIS_PACKAGE_PYIMPSPEC_BRIDGE "Copy eis_pyimpspec_bridge.py into bin/ (dev/CI)"
       ${_MS_EIS_PACKAGE_PYIMPSPEC_BRIDGE_DEFAULT})
set(_EIS_CPP_INCLUDE_DIRS
    ${CMAKE_CURRENT_SOURCE_DIR}/cpp
    ${CMAKE_CURRENT_SOURCE_DIR}/cpp/domain
    ${CMAKE_CURRENT_SOURCE_DIR}/cpp/service
    ${CMAKE_CURRENT_SOURCE_DIR}/cpp/engine
    ${CMAKE_CURRENT_SOURCE_DIR}/cpp/circuit
    ${CMAKE_CURRENT_SOURCE_DIR}/cpp/editor
    ${CMAKE_CURRENT_SOURCE_DIR}/cpp/impedance
    ${CMAKE_CURRENT_SOURCE_DIR}/cpp/io
    ${CMAKE_CURRENT_SOURCE_DIR}/cpp/plugin
)

set(_EIS_HAS_CERES FALSE)
if(MS_EIS_USE_CERES)
    find_package(Ceres CONFIG QUIET)
    if(Ceres_FOUND)
        set(_EIS_HAS_CERES TRUE)
        message(STATUS "EIS: Ceres Solver enabled for fitting")
    else()
        message(STATUS "EIS: Ceres not found — fitting uses Randles fallback (install via vcpkg: ceres)")
    endif()
endif()

add_library(eis SHARED
    cpp/domain/EisTypes.cpp
    cpp/domain/EisTypes.h
    cpp/domain/EisDataSet.cpp
    cpp/domain/EisDataSet.h
    cpp/engine/EisEngine.cpp
    cpp/engine/EisEngine_ivium.cpp
    cpp/engine/EisEngine_parse.cpp
    cpp/engine/EisEngine.h
    cpp/domain/EisProject.cpp
    cpp/domain/EisProject.h
    cpp/service/EisService.cpp
    cpp/service/EisService_project.cpp
    cpp/service/EisService_circuit.cpp
    cpp/service/EisService_data.cpp
    cpp/service/EisService_fit.cpp
    cpp/service/EisService_simulation.cpp
    cpp/service/EisService_state.cpp
    cpp/service/EisService_helpers.cpp
    cpp/service/EisService.h
    cpp/circuit/EisCircuitLayout.cpp
    cpp/circuit/EisCircuitLayout.h
    cpp/circuit/EisCdcAst.cpp
    cpp/circuit/EisCdcAst_parse.cpp
    cpp/circuit/EisCdcAst.h
    cpp/circuit/EisElementRegistry.cpp
    cpp/circuit/EisElementRegistry.h
    cpp/impedance/EisImpedanceCore.cpp
    cpp/impedance/EisImpedanceCore_primitives.cpp
    cpp/impedance/EisImpedanceCore_tlm.cpp
    cpp/impedance/EisImpedanceCore_parse.cpp
    cpp/impedance/EisImpedanceCore_defaults.cpp
    cpp/impedance/EisImpedanceCore_parameters.cpp
    cpp/impedance/EisImpedanceCore_parameters_rows.cpp
    cpp/impedance/EisImpedanceCore_eval.cpp
    cpp/impedance/EisImpedanceCore_eval_impedance.cpp
    cpp/impedance/EisImpedanceCore.h
    cpp/circuit/EisCircuitGraphCore.cpp
    cpp/circuit/EisCircuitGraphCore_helpers.cpp
    cpp/circuit/EisCircuitGraphCore_nodes.cpp
    cpp/circuit/EisCircuitGraphCore_layout.cpp
    cpp/circuit/EisCircuitGraphCore_mutations.cpp
    cpp/circuit/EisCircuitGraphCore_walk.cpp
    cpp/circuit/EisCircuitGraphCore_walk_container.cpp
    cpp/circuit/EisCircuitGraphCore_walk_fanout.cpp
    cpp/circuit/EisCircuitGraphCore.h
    cpp/circuit/EisCircuitValidator.cpp
    cpp/circuit/EisCircuitValidator.h
    cpp/editor/EisCircuitEditor.cpp
    cpp/editor/EisCircuitEditor_selection.cpp
    cpp/editor/EisCircuitEditor_palette.cpp
    cpp/editor/EisCircuitEditor_load.cpp
    cpp/editor/EisCircuitEditor_subcircuit.cpp
    cpp/editor/EisCircuitEditor_graph.cpp
    cpp/editor/EisCircuitEditor_preview.cpp
    cpp/editor/EisCircuitEditor_accept.cpp
    cpp/editor/EisCircuitEditor.h
    cpp/impedance/EisPyimpspecBridge.cpp
    cpp/impedance/EisPyimpspecBridge.h
    cpp/impedance/EisCeresFitter.cpp
    cpp/impedance/EisCeresFitter.h
    cpp/io/EisCsvParser.cpp
    cpp/io/EisCsvParser_table.cpp
    cpp/io/EisCsvParser_extract.cpp
    cpp/io/EisCsvParser.h
)

target_link_libraries(eis PRIVATE
    Qt6::Core
    Qt6::Qml
    Qt6::Quick
    Qt6::QuickDialogs2
    Qt6::Concurrent
)

if(_EIS_HAS_CERES)
    target_compile_definitions(eis PRIVATE MS_EIS_HAS_CERES=1)
    target_link_libraries(eis PRIVATE Ceres::ceres)
endif()

if(MS_EIS_FORCE_CPP_IMPEDANCE)
    target_compile_definitions(eis PRIVATE MS_EIS_FORCE_CPP_IMPEDANCE=1)
    message(STATUS "EIS: MS_EIS_FORCE_CPP_IMPEDANCE=ON (pyimpspec disabled for preview)")
elseif(CMAKE_BUILD_TYPE STREQUAL "Release" OR CMAKE_BUILD_TYPE STREQUAL "RelWithDebInfo"
       OR CMAKE_BUILD_TYPE STREQUAL "MinSizeRel")
    target_compile_definitions(eis PRIVATE MS_EIS_FORCE_CPP_IMPEDANCE=1)
    message(STATUS "EIS: Release build — MS_EIS_FORCE_CPP_IMPEDANCE enabled for preview")
endif()

function(ms_eis_apply_cpp_impedance_defs _target)
    if(TARGET ${_target})
        if(MS_EIS_FORCE_CPP_IMPEDANCE OR CMAKE_BUILD_TYPE STREQUAL "Release"
           OR CMAKE_BUILD_TYPE STREQUAL "RelWithDebInfo" OR CMAKE_BUILD_TYPE STREQUAL "MinSizeRel")
            target_compile_definitions(${_target} PRIVATE MS_EIS_FORCE_CPP_IMPEDANCE=1)
        endif()
    endif()
endfunction()

target_include_directories(eis PUBLIC
    ${_EIS_CPP_INCLUDE_DIRS}
    ${CMAKE_CURRENT_SOURCE_DIR}/include
)
set_target_properties(eis PROPERTIES
    AUTOMOC ON
    AUTORCC ON
    AUTOUIC ON
    WINDOWS_EXPORT_ALL_SYMBOLS ON
)
set_property(TARGET eis PROPERTY AUTOMOC_COMPILER_PREDEFINES OFF)

set_source_files_properties(qml/shared/EisDialogTheme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(eis
    URI Ms.EIS
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin/Ms/EIS"
    SOURCES
        cpp/service/EisService.h
        cpp/service/EisService.cpp
        cpp/editor/EisCircuitEditor.h
    QML_FILES
        qml/EisWorkspacePage.qml
        qml/shared/EisDialogTheme.qml
        qml/shared/EisDialogHeader.qml
        qml/shared/EisDialogFooter.qml
        qml/shared/EisDialogSeparator.qml
        qml/shared/EisSpectrumTable.qml
        qml/shared/EisPlotPanel.qml
        qml/shared/plot/EisPlotPanelAxisLogic.qml
        qml/shared/plot/EisPlotPanelPaintLogic.qml
        qml/shared/plot/EisPlotPanelDataLogic.qml
        qml/shared/plot/EisPlotCanvasArea.qml
        qml/shared/EisUnderlineTabBar.qml
        qml/shared/EisCircuitPreview.qml
        qml/shared/EisCircuitEditorStyle.qml
        qml/shared/EisCircuitEditorButton.qml
        qml/workspace/EisWorkspaceContent.qml
        qml/workspace/EisWorkspaceAutotest.qml
        qml/workspace/EisDatasetPage.qml
        qml/workspace/EisFittingPage.qml
        qml/workspace/fitting/EisFittingSidebar.qml
        qml/workspace/fitting/EisFittingPlotSection.qml
        qml/workspace/fitting/EisFittingTableLogic.qml
        qml/workspace/fitting/EisFittingHeavyPlotLogic.qml
        qml/workspace/EisFitResultsPanel.qml
        qml/workspace/EisSimulationPage.qml
        qml/workspace/EisSimulationContent.qml
        qml/dialogs/circuit/EisCircuitEditorCdcBar.qml
        qml/dialogs/circuit/EisCircuitEditorDialog.qml
        qml/dialogs/circuit/EisCircuitEditorDialogContent.qml
        qml/dialogs/circuit/EisCircuitSubcircuitDialog.qml
        qml/dialogs/circuit/EisCircuitEditorCanvas.qml
        qml/dialogs/circuit/EisCircuitEditorCanvasContent.qml
        qml/dialogs/circuit/EisCircuitEditorParametersPanel.qml
)

# libeis 含 qmlcache 生成的大体积 .cpp；MinGW 并行编译时易 OOM，且需 big-obj
if(MINGW OR CMAKE_CXX_COMPILER_ID STREQUAL "GNU")
    target_compile_options(eis PRIVATE -Wa,-mbig-obj)
    set_property(GLOBAL PROPERTY JOB_POOLS eis_heavy_compile=1)
    set_property(TARGET eis PROPERTY JOB_POOL_COMPILE eis_heavy_compile)
endif()

if(TARGET eisplugin)
    set_property(TARGET eisplugin PROPERTY AUTOMOC_COMPILER_PREDEFINES OFF)
    if(MINGW OR CMAKE_CXX_COMPILER_ID STREQUAL "GNU")
        target_compile_options(eisplugin PRIVATE -Wa,-mbig-obj)
    endif()
    set(_EIS_DEPLOY_DIR "${CMAKE_BINARY_DIR}/bin/Ms/EIS")
    # eisplugin.dll 依赖 libeis.dll；与 exe 同目录时通常可解析，复制到模块目录更稳妥
    add_custom_command(TARGET eisplugin POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E copy_if_different
            "$<TARGET_FILE:eis>"
            "${_EIS_DEPLOY_DIR}/$<TARGET_FILE_NAME:eis>"
        COMMAND ${CMAKE_COMMAND}
            -DEIS_QMLDIR=${_EIS_DEPLOY_DIR}/qmldir
            -P ${CMAKE_CURRENT_SOURCE_DIR}/cmake/patch_eis_qmldir.cmake
        COMMENT "Copy libeis next to eisplugin.dll and patch qmldir singleton"
    )
    if(MS_EIS_PACKAGE_PYIMPSPEC_BRIDGE)
        add_custom_command(TARGET eisplugin POST_BUILD
            COMMAND ${CMAKE_COMMAND} -E make_directory "${CMAKE_BINARY_DIR}/bin/scripts"
            COMMAND ${CMAKE_COMMAND} -E make_directory "${_EIS_DEPLOY_DIR}/scripts"
            COMMAND ${CMAKE_COMMAND} -E copy_if_different
                "${CMAKE_CURRENT_SOURCE_DIR}/scripts/eis_pyimpspec_bridge.py"
                "${CMAKE_BINARY_DIR}/bin/scripts/eis_pyimpspec_bridge.py"
            COMMAND ${CMAKE_COMMAND} -E copy_if_different
                "${CMAKE_CURRENT_SOURCE_DIR}/scripts/eis_pyimpspec_bridge.py"
                "${_EIS_DEPLOY_DIR}/scripts/eis_pyimpspec_bridge.py"
            COMMENT "Deploy pyimpspec bridge script (dev/CI)"
        )
    endif()
    # deploy-check / 子进程从 Ms/EIS 目录加载插件时需能解析 MinGW 运行时
    if(MINGW OR CMAKE_CXX_COMPILER_ID STREQUAL "GNU")
        get_filename_component(_MINGW_BIN_DIR "${CMAKE_CXX_COMPILER}" DIRECTORY)
        foreach(_mingw_runtime IN ITEMS libgcc_s_seh-1.dll libstdc++-6.dll libwinpthread-1.dll winpthread-1.dll)
            if(EXISTS "${_MINGW_BIN_DIR}/${_mingw_runtime}")
                add_custom_command(TARGET eisplugin POST_BUILD
                    COMMAND ${CMAKE_COMMAND} -E copy_if_different
                        "${_MINGW_BIN_DIR}/${_mingw_runtime}"
                        "${_EIS_DEPLOY_DIR}/${_mingw_runtime}"
                    COMMENT "Copy ${_mingw_runtime} next to eisplugin.dll"
                )
            endif()
        endforeach()
    endif()
endif()

# --- Automated perform-fit regression (no primary-host) ---
set(_EIS_TEST_CORE_SOURCES
    cpp/domain/EisTypes.cpp
    cpp/domain/EisDataSet.cpp
    cpp/engine/EisEngine.cpp
    cpp/engine/EisEngine_ivium.cpp
    cpp/engine/EisEngine_parse.cpp
    cpp/domain/EisProject.cpp
    cpp/service/EisService.cpp
    cpp/service/EisService_project.cpp
    cpp/service/EisService_circuit.cpp
    cpp/service/EisService_data.cpp
    cpp/service/EisService_fit.cpp
    cpp/service/EisService_simulation.cpp
    cpp/service/EisService_state.cpp
    cpp/service/EisService_helpers.cpp
    cpp/circuit/EisCircuitLayout.cpp
    cpp/circuit/EisCdcAst.cpp
    cpp/circuit/EisCdcAst_parse.cpp
    cpp/circuit/EisElementRegistry.cpp
    cpp/impedance/EisImpedanceCore.cpp
    cpp/impedance/EisImpedanceCore_primitives.cpp
    cpp/impedance/EisImpedanceCore_tlm.cpp
    cpp/impedance/EisImpedanceCore_parse.cpp
    cpp/impedance/EisImpedanceCore_defaults.cpp
    cpp/impedance/EisImpedanceCore_parameters.cpp
    cpp/impedance/EisImpedanceCore_parameters_rows.cpp
    cpp/impedance/EisImpedanceCore_eval.cpp
    cpp/impedance/EisImpedanceCore_eval_impedance.cpp
    cpp/circuit/EisCircuitGraphCore.cpp
    cpp/circuit/EisCircuitGraphCore_helpers.cpp
    cpp/circuit/EisCircuitGraphCore_nodes.cpp
    cpp/circuit/EisCircuitGraphCore_layout.cpp
    cpp/circuit/EisCircuitGraphCore_mutations.cpp
    cpp/circuit/EisCircuitGraphCore_walk.cpp
    cpp/circuit/EisCircuitGraphCore_walk_container.cpp
    cpp/circuit/EisCircuitGraphCore_walk_fanout.cpp
    cpp/editor/EisCircuitEditor.cpp
    cpp/editor/EisCircuitEditor_selection.cpp
    cpp/editor/EisCircuitEditor_palette.cpp
    cpp/editor/EisCircuitEditor_load.cpp
    cpp/editor/EisCircuitEditor_subcircuit.cpp
    cpp/editor/EisCircuitEditor_graph.cpp
    cpp/editor/EisCircuitEditor_preview.cpp
    cpp/editor/EisCircuitEditor_accept.cpp
    cpp/impedance/EisPyimpspecBridge.cpp
    cpp/impedance/EisCeresFitter.cpp
    cpp/io/EisCsvParser.cpp
    cpp/io/EisCsvParser_table.cpp
    cpp/io/EisCsvParser_extract.cpp
)
add_executable(eis_perform_fit_selftest
    tests/eis_perform_fit_selftest.cpp
    ${_EIS_TEST_CORE_SOURCES}
)
set_target_properties(eis_perform_fit_selftest PROPERTIES
    AUTOMOC ON
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
)
set_property(TARGET eis_perform_fit_selftest PROPERTY AUTOMOC_COMPILER_PREDEFINES OFF)
target_link_libraries(eis_perform_fit_selftest PRIVATE Qt6::Core Qt6::Qml Qt6::Concurrent)
target_include_directories(eis_perform_fit_selftest PRIVATE ${_EIS_CPP_INCLUDE_DIRS})
add_test(NAME eis_perform_fit_selftest COMMAND eis_perform_fit_selftest)

add_executable(eis_fitting_circuit_preview_selftest
    tests/eis_fitting_circuit_preview_selftest.cpp
    ${_EIS_TEST_CORE_SOURCES}
)
set_target_properties(eis_fitting_circuit_preview_selftest PROPERTIES
    AUTOMOC ON
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
)
set_property(TARGET eis_fitting_circuit_preview_selftest PROPERTY AUTOMOC_COMPILER_PREDEFINES OFF)
target_link_libraries(eis_fitting_circuit_preview_selftest PRIVATE Qt6::Core Qt6::Qml Qt6::Concurrent)
target_include_directories(eis_fitting_circuit_preview_selftest PRIVATE ${_EIS_CPP_INCLUDE_DIRS})
add_test(NAME eis_fitting_circuit_preview_selftest COMMAND eis_fitting_circuit_preview_selftest)
set_tests_properties(eis_fitting_circuit_preview_selftest PROPERTIES
    ENVIRONMENT "EC_EIS_SKIP_PYIMPSPEC=1"
)

add_executable(eis_circuit_layout_selftest
    tests/eis_circuit_layout_selftest.cpp
    cpp/circuit/EisCircuitLayout.cpp
    cpp/circuit/EisCdcAst.cpp
    cpp/circuit/EisCdcAst_parse.cpp
)
set(_EIS_GOLDEN_JSON_CPP tests/EisGoldenJson.cpp)
get_filename_component(_EC_HOST_REPO_ROOT "${CMAKE_CURRENT_SOURCE_DIR}/../../.." ABSOLUTE)
if(NOT EXISTS "${_EC_HOST_REPO_ROOT}/golden/manifest.json")
    set(_EC_HOST_REPO_ROOT "${CMAKE_SOURCE_DIR}")
endif()
set(_EIS_GOLDEN_ENV "EC_EIS_GOLDEN_DIR=${_EC_HOST_REPO_ROOT};EC_EIS_SKIP_PYIMPSPEC=1")

set(_EIS_GOLDEN_CORE_SOURCES
    ${_EIS_GOLDEN_JSON_CPP}
    cpp/circuit/EisCdcAst.cpp
    cpp/circuit/EisCdcAst_parse.cpp
    cpp/circuit/EisElementRegistry.cpp
    cpp/circuit/EisCircuitGraphCore.cpp
    cpp/circuit/EisCircuitGraphCore_helpers.cpp
    cpp/circuit/EisCircuitGraphCore_nodes.cpp
    cpp/circuit/EisCircuitGraphCore_layout.cpp
    cpp/circuit/EisCircuitGraphCore_mutations.cpp
    cpp/circuit/EisCircuitGraphCore_walk.cpp
    cpp/circuit/EisCircuitGraphCore_walk_container.cpp
    cpp/circuit/EisCircuitGraphCore_walk_fanout.cpp
    cpp/circuit/EisCircuitValidator.cpp
    cpp/impedance/EisImpedanceCore.cpp
    cpp/impedance/EisImpedanceCore_primitives.cpp
    cpp/impedance/EisImpedanceCore_tlm.cpp
    cpp/impedance/EisImpedanceCore_parse.cpp
    cpp/impedance/EisImpedanceCore_defaults.cpp
    cpp/impedance/EisImpedanceCore_parameters.cpp
    cpp/impedance/EisImpedanceCore_parameters_rows.cpp
    cpp/impedance/EisImpedanceCore_eval.cpp
    cpp/impedance/EisImpedanceCore_eval_impedance.cpp
)

add_executable(eis_golden_json_selftest
    tests/eis_golden_json_selftest.cpp
    ${_EIS_GOLDEN_CORE_SOURCES}
)
set_target_properties(eis_golden_json_selftest PROPERTIES
    AUTOMOC OFF
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
)
target_link_libraries(eis_golden_json_selftest PRIVATE Qt6::Core)
target_include_directories(eis_golden_json_selftest PRIVATE ${_EIS_CPP_INCLUDE_DIRS} ${CMAKE_CURRENT_SOURCE_DIR}/tests)
if(WIN32 AND MINGW)
    target_link_options(eis_golden_json_selftest PRIVATE "-Wl,--stack,8388608")
endif()
add_test(NAME eis_golden_json_selftest COMMAND eis_golden_json_selftest)
set_tests_properties(eis_golden_json_selftest PROPERTIES ENVIRONMENT "${_EIS_GOLDEN_ENV}")

add_executable(eis_cdc_ast_selftest
    tests/eis_cdc_ast_selftest.cpp
    ${_EIS_GOLDEN_CORE_SOURCES}
)
set_target_properties(eis_cdc_ast_selftest PROPERTIES
    AUTOMOC OFF
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
)
target_link_libraries(eis_cdc_ast_selftest PRIVATE Qt6::Core)
target_include_directories(eis_cdc_ast_selftest PRIVATE ${_EIS_CPP_INCLUDE_DIRS} ${CMAKE_CURRENT_SOURCE_DIR}/tests)
add_test(NAME eis_cdc_ast_selftest COMMAND eis_cdc_ast_selftest)
set_tests_properties(eis_cdc_ast_selftest PROPERTIES ENVIRONMENT "${_EIS_GOLDEN_ENV}")

add_executable(eis_cdc_golden_selftest
    tests/eis_cdc_golden_selftest.cpp
    ${_EIS_GOLDEN_CORE_SOURCES}
)
set_target_properties(eis_cdc_golden_selftest PROPERTIES
    AUTOMOC OFF
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
)
target_link_libraries(eis_cdc_golden_selftest PRIVATE Qt6::Core)
target_include_directories(eis_cdc_golden_selftest PRIVATE ${_EIS_CPP_INCLUDE_DIRS} ${CMAKE_CURRENT_SOURCE_DIR}/tests)
if(WIN32 AND MINGW)
    target_link_options(eis_cdc_golden_selftest PRIVATE "-Wl,--stack,8388608")
endif()
add_test(NAME eis_cdc_golden_selftest COMMAND eis_cdc_golden_selftest)
set_tests_properties(eis_cdc_golden_selftest PROPERTIES ENVIRONMENT "${_EIS_GOLDEN_ENV}")

add_executable(eis_circuit_graph_selftest
    tests/eis_circuit_graph_selftest.cpp
    cpp/circuit/EisCircuitGraphCore.cpp
    cpp/circuit/EisCircuitGraphCore_helpers.cpp
    cpp/circuit/EisCircuitGraphCore_nodes.cpp
    cpp/circuit/EisCircuitGraphCore_layout.cpp
    cpp/circuit/EisCircuitGraphCore_mutations.cpp
    cpp/circuit/EisCircuitGraphCore_walk.cpp
    cpp/circuit/EisCircuitGraphCore_walk_container.cpp
    cpp/circuit/EisCircuitGraphCore_walk_fanout.cpp
    cpp/circuit/EisCdcAst.cpp
    cpp/circuit/EisCdcAst_parse.cpp
    cpp/circuit/EisElementRegistry.cpp
)
set_target_properties(eis_circuit_graph_selftest PROPERTIES
    AUTOMOC OFF
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
)
target_link_libraries(eis_circuit_graph_selftest PRIVATE Qt6::Core)
target_include_directories(eis_circuit_graph_selftest PRIVATE ${_EIS_CPP_INCLUDE_DIRS})
add_test(NAME eis_circuit_graph_selftest COMMAND eis_circuit_graph_selftest)
set_tests_properties(eis_circuit_graph_selftest PROPERTIES ENVIRONMENT "${_EIS_GOLDEN_ENV}")

add_executable(eis_impedance_core_selftest
    tests/eis_impedance_core_selftest.cpp
    cpp/circuit/EisElementRegistry.cpp
    cpp/impedance/EisImpedanceCore.cpp
    cpp/impedance/EisImpedanceCore_primitives.cpp
    cpp/impedance/EisImpedanceCore_tlm.cpp
    cpp/impedance/EisImpedanceCore_parse.cpp
    cpp/impedance/EisImpedanceCore_defaults.cpp
    cpp/impedance/EisImpedanceCore_parameters.cpp
    cpp/impedance/EisImpedanceCore_parameters_rows.cpp
    cpp/impedance/EisImpedanceCore_eval.cpp
    cpp/impedance/EisImpedanceCore_eval_impedance.cpp
    cpp/circuit/EisCdcAst.cpp
    cpp/circuit/EisCdcAst_parse.cpp
)
set_target_properties(eis_impedance_core_selftest PROPERTIES
    AUTOMOC OFF
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
)
target_link_libraries(eis_impedance_core_selftest PRIVATE Qt6::Core)
target_include_directories(eis_impedance_core_selftest PRIVATE ${_EIS_CPP_INCLUDE_DIRS})
add_test(NAME eis_impedance_core_selftest COMMAND eis_impedance_core_selftest)
set_tests_properties(eis_impedance_core_selftest PROPERTIES ENVIRONMENT "${_EIS_GOLDEN_ENV}")

add_executable(eis_element_registry_selftest
    tests/eis_element_registry_selftest.cpp
    cpp/circuit/EisCdcAst.cpp
    cpp/circuit/EisCdcAst_parse.cpp
    cpp/circuit/EisElementRegistry.cpp
)
set_target_properties(eis_element_registry_selftest PROPERTIES
    AUTOMOC OFF
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
)
target_link_libraries(eis_element_registry_selftest PRIVATE Qt6::Core)
target_include_directories(eis_element_registry_selftest PRIVATE ${_EIS_CPP_INCLUDE_DIRS})
add_test(NAME eis_element_registry_selftest COMMAND eis_element_registry_selftest)
set_tests_properties(eis_element_registry_selftest PROPERTIES ENVIRONMENT "${_EIS_GOLDEN_ENV}")

add_executable(eis_circuit_editor_selftest
    tests/eis_circuit_editor_selftest.cpp
    cpp/editor/EisCircuitEditor.cpp
    cpp/editor/EisCircuitEditor_selection.cpp
    cpp/editor/EisCircuitEditor_palette.cpp
    cpp/editor/EisCircuitEditor_load.cpp
    cpp/editor/EisCircuitEditor_subcircuit.cpp
    cpp/editor/EisCircuitEditor_graph.cpp
    cpp/editor/EisCircuitEditor_preview.cpp
    cpp/editor/EisCircuitEditor_accept.cpp
    cpp/circuit/EisCircuitGraphCore.cpp
    cpp/circuit/EisCircuitGraphCore_helpers.cpp
    cpp/circuit/EisCircuitGraphCore_nodes.cpp
    cpp/circuit/EisCircuitGraphCore_layout.cpp
    cpp/circuit/EisCircuitGraphCore_mutations.cpp
    cpp/circuit/EisCircuitGraphCore_walk.cpp
    cpp/circuit/EisCircuitGraphCore_walk_container.cpp
    cpp/circuit/EisCircuitGraphCore_walk_fanout.cpp
    cpp/circuit/EisCircuitValidator.cpp
    cpp/circuit/EisCdcAst.cpp
    cpp/circuit/EisCdcAst_parse.cpp
    cpp/circuit/EisElementRegistry.cpp
    cpp/impedance/EisImpedanceCore.cpp
    cpp/impedance/EisImpedanceCore_primitives.cpp
    cpp/impedance/EisImpedanceCore_tlm.cpp
    cpp/impedance/EisImpedanceCore_parse.cpp
    cpp/impedance/EisImpedanceCore_defaults.cpp
    cpp/impedance/EisImpedanceCore_parameters.cpp
    cpp/impedance/EisImpedanceCore_parameters_rows.cpp
    cpp/impedance/EisImpedanceCore_eval.cpp
    cpp/impedance/EisImpedanceCore_eval_impedance.cpp
    cpp/impedance/EisPyimpspecBridge.cpp
)
set_target_properties(eis_circuit_layout_selftest PROPERTIES
    AUTOMOC OFF
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
)
target_link_libraries(eis_circuit_layout_selftest PRIVATE Qt6::Core)
target_include_directories(eis_circuit_layout_selftest PRIVATE ${_EIS_CPP_INCLUDE_DIRS})
if(WIN32 AND MINGW)
    target_link_options(eis_circuit_layout_selftest PRIVATE "-Wl,--stack,8388608")
endif()
add_test(NAME eis_circuit_layout_selftest COMMAND eis_circuit_layout_selftest)

set_target_properties(eis_circuit_editor_selftest PROPERTIES
    AUTOMOC ON
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
)
set_property(TARGET eis_circuit_editor_selftest PROPERTY AUTOMOC_COMPILER_PREDEFINES OFF)
target_link_libraries(eis_circuit_editor_selftest PRIVATE Qt6::Core Qt6::Concurrent)
target_include_directories(eis_circuit_editor_selftest PRIVATE ${_EIS_CPP_INCLUDE_DIRS})
ms_eis_apply_cpp_impedance_defs(eis_circuit_editor_selftest)
add_test(NAME eis_circuit_editor_selftest COMMAND eis_circuit_editor_selftest)
set_tests_properties(eis_circuit_editor_selftest PROPERTIES ENVIRONMENT "${_EIS_GOLDEN_ENV}")

if(_EIS_HAS_CERES)
    add_executable(eis_ceres_fit_selftest
        tests/eis_ceres_fit_selftest.cpp
        cpp/impedance/EisCeresFitter.cpp
        cpp/impedance/EisPyimpspecBridge.cpp
        cpp/domain/EisDataSet.cpp
        cpp/domain/EisTypes.cpp
        cpp/engine/EisEngine.cpp
        cpp/engine/EisEngine_ivium.cpp
        cpp/engine/EisEngine_parse.cpp
        cpp/io/EisCsvParser.cpp
        cpp/io/EisCsvParser_table.cpp
        cpp/io/EisCsvParser_extract.cpp
    )
    set_target_properties(eis_ceres_fit_selftest PROPERTIES
        AUTOMOC OFF
        RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
    )
    target_compile_definitions(eis_ceres_fit_selftest PRIVATE MS_EIS_HAS_CERES=1)
    target_link_libraries(eis_ceres_fit_selftest PRIVATE Qt6::Core Ceres::ceres)
    target_include_directories(eis_ceres_fit_selftest PRIVATE ${_EIS_CPP_INCLUDE_DIRS})
    add_test(NAME eis_ceres_fit_selftest COMMAND eis_ceres_fit_selftest)
endif()

if(TARGET eisplugin)
    add_executable(eis_fitting_ui_selftest
        tests/eis_fitting_ui_selftest.cpp
    )
    set_target_properties(eis_fitting_ui_selftest PROPERTIES
        AUTOMOC OFF
        RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
    )
    if(WIN32)
        if(MINGW)
            target_link_options(eis_fitting_ui_selftest PRIVATE "-Wl,--stack,8388608")
        else()
            target_link_options(eis_fitting_ui_selftest PRIVATE "LINKER:/STACK:8388608")
        endif()
    endif()
    target_link_libraries(eis_fitting_ui_selftest PRIVATE
        Qt6::Core
        Qt6::Gui
        Qt6::Qml
        Qt6::Quick
        Qt6::QuickControls2
    )
    target_include_directories(eis_fitting_ui_selftest PRIVATE ${_EIS_CPP_INCLUDE_DIRS})
    add_dependencies(eis_fitting_ui_selftest eisplugin)

    set(_EIS_STUB_QTBASE "${CMAKE_CURRENT_SOURCE_DIR}/tests/stubs")
    add_custom_command(TARGET eis_fitting_ui_selftest POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E copy_directory
            "${_EIS_STUB_QTBASE}"
            "${CMAKE_BINARY_DIR}/bin/stubs"
        COMMENT "Deploy qtbase stub for eis_fitting_ui_selftest"
    )
    add_test(NAME eis_fitting_ui_selftest
        COMMAND eis_fitting_ui_selftest
        WORKING_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
    )
    set_tests_properties(eis_fitting_ui_selftest PROPERTIES
        ENVIRONMENT "EC_EIS_AUTOTEST=1"
    )

    add_executable(eis_fitting_preview_integration_ui_selftest
        tests/eis_fitting_preview_integration_ui_selftest.cpp
    )
    set_target_properties(eis_fitting_preview_integration_ui_selftest PROPERTIES
        AUTOMOC OFF
        RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
    )
    if(WIN32)
        if(MINGW)
            target_link_options(eis_fitting_preview_integration_ui_selftest PRIVATE "-Wl,--stack,8388608")
        else()
            target_link_options(eis_fitting_preview_integration_ui_selftest PRIVATE "LINKER:/STACK:8388608")
        endif()
    endif()
    target_link_libraries(eis_fitting_preview_integration_ui_selftest PRIVATE
        Qt6::Core
        Qt6::Gui
        Qt6::Qml
        Qt6::Quick
        Qt6::QuickControls2
    )
    add_dependencies(eis_fitting_preview_integration_ui_selftest eisplugin)
    add_custom_command(TARGET eis_fitting_preview_integration_ui_selftest POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E copy_directory
            "${_EIS_STUB_QTBASE}"
            "${CMAKE_BINARY_DIR}/bin/stubs"
        COMMENT "Deploy qtbase stub for eis_fitting_preview_integration_ui_selftest"
    )
    add_test(NAME eis_fitting_preview_integration_ui_selftest
        COMMAND eis_fitting_preview_integration_ui_selftest
        WORKING_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
    )
    set_tests_properties(eis_fitting_preview_integration_ui_selftest PROPERTIES
        ENVIRONMENT "EC_EIS_INTEGRATION_TEST=1;EC_EIS_SKIP_PYIMPSPEC=1;EC_EIS_INTEGRATION_CDC=[R([RC])]"
    )
endif()

add_custom_target(eis_release_packaging_verify
    DEPENDS
        eis_circuit_editor_selftest
        eis_impedance_core_selftest
        eis_golden_json_selftest
    COMMENT "EIS Release verify — C++ impedance selftests (tools/verify_eis_release_packaging.ps1 -Fast)"
)
