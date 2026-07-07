cmake_minimum_required(VERSION 3.16)

if(NOT DEFINED MODULE_DIR)
    message(FATAL_ERROR "fix_ms_qml_module_prefer.cmake: MODULE_DIR not set")
endif()

set(_qmldir "${MODULE_DIR}/qmldir")
if(NOT EXISTS "${_qmldir}")
    message(STATUS "fix_ms_qml_module_prefer: skip missing ${_qmldir}")
    return()
endif()

file(READ "${_qmldir}" _content)
string(REGEX REPLACE "prefer :/qt/qml/ec/[^\r\n]*/\r?\n" "" _content "${_content}")
file(WRITE "${_qmldir}" "${_content}")

message(STATUS "fix_ms_qml_module_prefer: patched ${_qmldir}")
