cmake_minimum_required(VERSION 3.21)
project(eis LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.5 REQUIRED COMPONENTS Core Qml Quick QuickDialogs2 Concurrent)

add_library(eis SHARED
    cpp/EisTypes.cpp
    cpp/EisTypes.h
    cpp/EisDataSet.cpp
    cpp/EisDataSet.h
    cpp/EisEngine.cpp
    cpp/EisEngine.h
    cpp/EisProject.cpp
    cpp/EisProject.h
    cpp/EisService.cpp
    cpp/EisService.h
    cpp/EisCircuitLayout.cpp
    cpp/EisCircuitLayout.h
    cpp/EisCsvParser.cpp
    cpp/EisCsvParser.h
)

target_link_libraries(eis PRIVATE
    Qt6::Core
    Qt6::Qml
    Qt6::Quick
    Qt6::QuickDialogs2
    Qt6::Concurrent
)

target_include_directories(eis PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/cpp)
set_target_properties(eis PROPERTIES
    AUTOMOC ON
    AUTORCC ON
    AUTOUIC ON
    WINDOWS_EXPORT_ALL_SYMBOLS ON
)
set_property(TARGET eis PROPERTY AUTOMOC_COMPILER_PREDEFINES OFF)

# -Wa,-mbig-obj is only needed for generated QML cache objects (eisplugin), not libeis cpp sources.

qt_add_qml_module(eis
    URI Ms.EIS
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin/Ms/EIS"
    SOURCES
        cpp/EisService.h
        cpp/EisService.cpp
    QML_FILES
        qml/EisWorkspacePage.qml
        qml/components/EisSpectrumTable.qml
        qml/components/EisPlotPanel.qml
        qml/components/EisUnderlineTabBar.qml
        qml/components/EisCircuitPreview.qml
        qml/dataset/EisDatasetPage.qml
        qml/fitting/EisFittingPage.qml
        qml/fitting/EisFitResultsPanel.qml
        qml/simulation/EisSimulationPage.qml
)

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
    # deploy-check / 子进程从 Ms/EIS 目录加载插件时需能解析 MinGW 运行时
    if(MINGW OR CMAKE_CXX_COMPILER_ID STREQUAL "GNU")
        get_filename_component(_MINGW_BIN_DIR "${CMAKE_CXX_COMPILER}" DIRECTORY)
        foreach(_mingw_runtime IN ITEMS libgcc_s_seh-1.dll libstdc++-6.dll winpthread-1.dll)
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
    cpp/EisTypes.cpp
    cpp/EisDataSet.cpp
    cpp/EisEngine.cpp
    cpp/EisProject.cpp
    cpp/EisService.cpp
    cpp/EisCircuitLayout.cpp
    cpp/EisCsvParser.cpp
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
target_include_directories(eis_perform_fit_selftest PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/cpp)
add_test(NAME eis_perform_fit_selftest COMMAND eis_perform_fit_selftest)

add_executable(eis_circuit_layout_selftest
    tests/eis_circuit_layout_selftest.cpp
    cpp/EisCircuitLayout.cpp
)
set_target_properties(eis_circuit_layout_selftest PROPERTIES
    AUTOMOC OFF
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
)
target_link_libraries(eis_circuit_layout_selftest PRIVATE Qt6::Core)
target_include_directories(eis_circuit_layout_selftest PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/cpp)
if(WIN32 AND MINGW)
    target_link_options(eis_circuit_layout_selftest PRIVATE "-Wl,--stack,8388608")
endif()
add_test(NAME eis_circuit_layout_selftest COMMAND eis_circuit_layout_selftest)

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
    target_include_directories(eis_fitting_ui_selftest PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/cpp)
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
endif()
