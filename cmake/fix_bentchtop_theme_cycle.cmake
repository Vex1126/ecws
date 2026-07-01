# Break Bentchtop.Theme singleton self-import cycle and strip qrc `prefer` lines
# so filesystem copies under bin/qml/Bentchtop win over plugin-embedded qmldir.
cmake_minimum_required(VERSION 3.16)

if(NOT DEFINED BENTCHTOP_QML_ROOT)
    message(FATAL_ERROR "fix_bentchtop_theme_cycle.cmake: BENTCHTOP_QML_ROOT not set")
endif()

if(NOT EXISTS "${BENTCHTOP_QML_ROOT}")
    message(STATUS "fix_bentchtop_theme_cycle: skip missing ${BENTCHTOP_QML_ROOT}")
    return()
endif()

set(_theme_dir "${BENTCHTOP_QML_ROOT}/Theme")
if(EXISTS "${_theme_dir}")
    set(_files ThemeColors.qml ThemeMetrics.qml ThemeTypography.qml)
    foreach(_name IN LISTS _files)
        set(_path "${_theme_dir}/${_name}")
        if(NOT EXISTS "${_path}")
            continue()
        endif()
        file(READ "${_path}" _content)
        string(REPLACE "import Bentchtop.Theme 1.0\r\n" "" _content "${_content}")
        string(REPLACE "import Bentchtop.Theme 1.0\n" "" _content "${_content}")
        file(WRITE "${_path}" "${_content}")
    endforeach()
endif()

file(GLOB_RECURSE _qmldir_files RELATIVE "${BENTCHTOP_QML_ROOT}" "${BENTCHTOP_QML_ROOT}/*/qmldir")
foreach(_rel IN LISTS _qmldir_files)
    set(_qmldir "${BENTCHTOP_QML_ROOT}/${_rel}")
    file(READ "${_qmldir}" _qmldir_content)
    string(REGEX REPLACE "prefer :/qt/qml/Bentchtop/[^\r\n]*\r?\n" "" _qmldir_content "${_qmldir_content}")
    file(WRITE "${_qmldir}" "${_qmldir_content}")
endforeach()

message(STATUS "fix_bentchtop_theme_cycle: patched ${BENTCHTOP_QML_ROOT}")
