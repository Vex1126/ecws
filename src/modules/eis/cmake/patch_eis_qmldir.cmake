# Ensures Ms.EIS qmldir declares the C++ singleton (pyimpspec-style EisService facade).
if(NOT DEFINED EIS_QMLDIR OR NOT EXISTS "${EIS_QMLDIR}")
    message(FATAL_ERROR "patch_eis_qmldir: EIS_QMLDIR missing or not found: ${EIS_QMLDIR}")
endif()

file(READ "${EIS_QMLDIR}" _content)
if(_content MATCHES "singleton EisService")
    return()
endif()

file(APPEND "${EIS_QMLDIR}" "singleton EisService 1.0\n")
message(STATUS "patch_eis_qmldir: appended singleton EisService to ${EIS_QMLDIR}")
