cmake_minimum_required(VERSION 3.21)
project(eis LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.5 REQUIRED COMPONENTS Core Qml Quick QuickDialogs2)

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
)

target_include_directories(eis PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/cpp)
set_target_properties(eis PROPERTIES AUTOMOC ON AUTORCC ON AUTOUIC ON)
set_property(TARGET eis PROPERTY AUTOMOC_COMPILER_PREDEFINES OFF)

if(MINGW OR CMAKE_CXX_COMPILER_ID STREQUAL "GNU")
    target_compile_options(eis PRIVATE -Wa,-mbig-obj)
endif()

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
