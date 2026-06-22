# Deploy Qt shared libraries, plugins and QML imports for ecws-daemon packaging.
# windeployqt on MinGW Qt 6.5 may fail with "Unable to find the platform plugin"
# when plugin PE debug flags disagree with the release executable; this script
# copies the required runtime files explicitly.

if(NOT DEPLOY_DIR)
    message(FATAL_ERROR "DEPLOY_DIR is required")
endif()
if(NOT CMAKE_SOURCE_DIR)
    message(FATAL_ERROR "CMAKE_SOURCE_DIR is required")
endif()

set(_QT_ROOT "")
if(QT_ROOT)
    set(_QT_ROOT "${QT_ROOT}")
elseif(Qt6_DIR)
    get_filename_component(_QT_ROOT "${Qt6_DIR}/../../.." ABSOLUTE)
elseif(DEFINED ENV{CMAKE_PREFIX_PATH})
    string(REPLACE "\\" "/" _QT_ROOT "$ENV{CMAKE_PREFIX_PATH}")
    string(REPLACE ";" " " _QT_ROOT "${_QT_ROOT}")
    string(REGEX REPLACE " .*" "" _QT_ROOT "${_QT_ROOT}")
endif()
if(NOT _QT_ROOT OR NOT EXISTS "${_QT_ROOT}/bin/Qt6Core.dll")
    message(FATAL_ERROR "Qt root not found (set QT_ROOT or CMAKE_PREFIX_PATH)")
endif()

set(_QT_BIN "${_QT_ROOT}/bin")
set(_QT_PLUGINS "${_QT_ROOT}/plugins")
set(_QT_QML "${_QT_ROOT}/qml")

if(NOT EC_HOST_DAEMON_EXE_NAME)
    set(EC_HOST_DAEMON_EXE_NAME "ecws-daemon")
endif()
set(_EXE "${DEPLOY_DIR}/${EC_HOST_DAEMON_EXE_NAME}.exe")
if(NOT EXISTS "${_EXE}")
    message(FATAL_ERROR "${EC_HOST_DAEMON_EXE_NAME}.exe not found: ${_EXE}")
endif()

# Copy all Qt6 runtime DLLs: QML plugins pull in transitive Qt6* deps (e.g.
# Qt6QmlWorkerScript, Qt6QuickDialogs2Utils) that are easy to miss by hand.
file(GLOB _QT_DLL_FILES "${_QT_BIN}/Qt6*.dll")

message(STATUS "Deploying Qt runtime from ${_QT_ROOT} -> ${DEPLOY_DIR}")
foreach(_src IN LISTS _QT_DLL_FILES)
    get_filename_component(_dll_name "${_src}" NAME)
    file(COPY "${_src}" DESTINATION "${DEPLOY_DIR}")
    message(STATUS "  Qt DLL: ${_dll_name}")
endforeach()

set(_PLUGIN_TYPES platforms imageformats iconengines networkinformation tls styles sqldrivers)
foreach(_ptype IN LISTS _PLUGIN_TYPES)
    set(_plugin_src "${_QT_PLUGINS}/${_ptype}")
    if(EXISTS "${_plugin_src}")
        file(COPY "${_plugin_src}" DESTINATION "${DEPLOY_DIR}/plugins")
    endif()
endforeach()

set(_QML_IMPORTS
    QtQml
    QtQuick
    QtQuick/Controls
    QtQuick/Controls/Basic
    QtQuick/Controls/Basic/impl
    QtQuick/Controls/Fusion
    QtQuick/Controls/Fusion/impl
    QtQuick/Controls/Material
    QtQuick/Controls/Material/impl
    QtQuick/Controls/Imagine
    QtQuick/Controls/Imagine/impl
    QtQuick/Controls/Universal
    QtQuick/Controls/Universal/impl
    QtQuick/Controls/Windows
    QtQuick/Controls/impl
    QtQuick/Templates
    QtQuick/Window
    QtQuick/Layouts
    QtQuick/Shapes
    QtQuick/NativeStyle
    QtQuick/Dialogs
    QtQuick/Dialogs/quickimpl
)

foreach(_qml_mod IN LISTS _QML_IMPORTS)
    set(_qml_src "${_QT_QML}/${_qml_mod}")
    if(EXISTS "${_qml_src}")
        get_filename_component(_qml_parent "${_qml_mod}" DIRECTORY)
        if(_qml_parent STREQUAL "" OR _qml_parent STREQUAL ".")
            file(COPY "${_qml_src}" DESTINATION "${DEPLOY_DIR}/qml")
        else()
            file(COPY "${_qml_src}" DESTINATION "${DEPLOY_DIR}/qml/${_qml_parent}")
        endif()
    endif()
endforeach()

# Optional: refine QML set via qmlimportscanner when available.
find_program(_QMLIMPORTSCANNER qmlimportscanner HINTS "${_QT_BIN}")
if(_QMLIMPORTSCANNER)
    set(_SCAN_ROOTS
        "${CMAKE_SOURCE_DIR}/src/platform/qt-daemon"
        "${CMAKE_SOURCE_DIR}/src/platform/qt-base"
        "${CMAKE_SOURCE_DIR}/src/platform/qml-benchtop"
        "${CMAKE_SOURCE_DIR}/instruments/equipment_connection"
        "${CMAKE_SOURCE_DIR}/methods/method_management"
        "${CMAKE_SOURCE_DIR}/src/modules/primary_ui"
        "${CMAKE_SOURCE_DIR}/src/modules/eis"
        "${CMAKE_SOURCE_DIR}/dataprocess/data_processing"
        "${CMAKE_SOURCE_DIR}/dataprocess/ec_control"
        "${CMAKE_SOURCE_DIR}/dataprocess/ec_graph"
        "${CMAKE_SOURCE_DIR}/dataprocess/ec_data_processing"
    )
    set(_scan_out "${DEPLOY_DIR}/.qmlimports.json")
    set(_scan_args -importPath "${_QT_QML}" -out "${_scan_out}")
    foreach(_root IN LISTS _SCAN_ROOTS)
        if(EXISTS "${_root}")
            list(APPEND _scan_args -rootPath "${_root}")
        endif()
    endforeach()
    if(CMAKE_CROSSCOMPILING)
        list(APPEND _scan_args -cmake-out-dir "${CMAKE_BINARY_DIR}")
    endif()
    execute_process(
        COMMAND "${_QMLIMPORTSCANNER}" ${_scan_args}
        RESULT_VARIABLE _scan_result
        OUTPUT_QUIET ERROR_QUIET
    )
    if(_scan_result EQUAL 0 AND EXISTS "${_scan_out}")
        file(READ "${_scan_out}" _scan_json)
        string(REGEX MATCHALL "\"relativePath\"[[:space:]]*:[[:space:]]*\"([^\"]+)\"" _scan_matches "${_scan_json}")
        foreach(_m IN LISTS _scan_matches)
            string(REGEX REPLACE ".*\"([^\"]+)\".*" "\\1" _rel "${_m}")
            if(_rel MATCHES "^qml/")
                string(SUBSTRING "${_rel}" 4 -1 _sub)
                set(_extra_src "${_QT_ROOT}/${_rel}")
                if(EXISTS "${_extra_src}")
                    get_filename_component(_extra_parent "${_sub}" DIRECTORY)
                    if(_extra_parent STREQUAL "" OR _extra_parent STREQUAL ".")
                        file(COPY "${_extra_src}" DESTINATION "${DEPLOY_DIR}/qml")
                    else()
                        file(COPY "${_extra_src}" DESTINATION "${DEPLOY_DIR}/qml/${_extra_parent}")
                    endif()
                endif()
            endif()
        endforeach()
        file(REMOVE "${_scan_out}")
    endif()
endif()

if(NOT EXISTS "${DEPLOY_DIR}/plugins/platforms/qwindows.dll")
    message(FATAL_ERROR "Missing plugins/platforms/qwindows.dll after Qt deploy")
endif()
if(NOT EXISTS "${DEPLOY_DIR}/Qt6Core.dll")
    message(FATAL_ERROR "Missing Qt6Core.dll after Qt deploy")
endif()
if(NOT EXISTS "${DEPLOY_DIR}/Qt6QmlWorkerScript.dll")
    message(FATAL_ERROR "Missing Qt6QmlWorkerScript.dll after Qt deploy (QtQuick QML import will fail)")
endif()
if(NOT EXISTS "${DEPLOY_DIR}/plugins/sqldrivers/qsqlite.dll")
    message(FATAL_ERROR "Missing plugins/sqldrivers/qsqlite.dll after Qt deploy")
endif()

if(MINGW_BIN_DIR)
    foreach(_rt IN ITEMS libgcc_s_seh-1.dll libstdc++-6.dll libwinpthread-1.dll winpthread-1.dll)
        set(_rt_src "${MINGW_BIN_DIR}/${_rt}")
        if(EXISTS "${_rt_src}")
            file(COPY "${_rt_src}" DESTINATION "${DEPLOY_DIR}")
        endif()
    endforeach()
endif()

if(NOT EXISTS "${DEPLOY_DIR}/libwinpthread-1.dll")
    message(WARNING "libwinpthread-1.dll not deployed (Qt6Core may fail to start)")
endif()

message(STATUS "Qt runtime deploy OK: ${DEPLOY_DIR}")
