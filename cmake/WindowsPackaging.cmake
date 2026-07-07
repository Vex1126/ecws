# Windows installer / packaging (CPack NSIS + stage target for Qt IFW).
# Build installer:
#   cmake --build <build-dir> --config Release --target daemon
#   cmake --build <build-dir> --target stage-windows-installer
#   powershell -File scripts/build-windows-installer.ps1
# Or CPack only:
#   cmake --install <build-dir> --prefix <stage-dir>
#   cpack -G NSIS

if(NOT WIN32)
    return()
endif()

find_package(Python3 COMPONENTS Interpreter QUIET)

set(EC_HOST_APP_NAME "电化学工作站")
set(EC_HOST_APP_VENDOR "上海仪电科学仪器股份有限公司")
set(EC_HOST_APP_VERSION "3.2.1")

if(EXISTS "${CMAKE_SOURCE_DIR}/config/brand-config.json")
    file(READ "${CMAKE_SOURCE_DIR}/config/brand-config.json" _ec_brand_json)
    string(REGEX MATCH "\"name\"[[:space:]]*:[[:space:]]*\"([^\"]+)\"" _ "${_ec_brand_json}")
    if(CMAKE_MATCH_1)
        set(EC_HOST_APP_NAME "${CMAKE_MATCH_1}")
    endif()
    string(REGEX MATCH "\"company\"[[:space:]]*:[[:space:]]*\"([^\"]+)\"" _ "${_ec_brand_json}")
    if(CMAKE_MATCH_1)
        set(EC_HOST_APP_VENDOR "${CMAKE_MATCH_1}")
    endif()
    string(REGEX MATCH "\"version\"[[:space:]]*:[[:space:]]*\"V?([^\"]+)\"" _ "${_ec_brand_json}")
    if(CMAKE_MATCH_1)
        set(EC_HOST_APP_VERSION "${CMAKE_MATCH_1}")
    endif()
endif()

set(_EC_PKG_DATA_DIR "${CMAKE_SOURCE_DIR}/installer/packages/com.mshost.core/data")
set(_EC_PKG_DOCS_DIR "${CMAKE_SOURCE_DIR}/installer/packages/com.mshost.docs/data")
set(_EC_USER_GUIDE "${CMAKE_SOURCE_DIR}/doc/ec-host-user-guide.md")

set(_EC_MIGRATIONS_ROOT "")
if(DEFINED BENTCHTOP_PREFIX AND EXISTS "${BENTCHTOP_PREFIX}/plugins/bentchtop")
    set(_EC_MIGRATIONS_ROOT "${BENTCHTOP_PREFIX}/plugins/bentchtop")
endif()

if(TARGET daemon AND _EC_MIGRATIONS_ROOT AND Python3_EXECUTABLE)
    set(_EC_PLATFORM_DB_SEED "${CMAKE_BINARY_DIR}/bin/config/seed/platform.db")
    add_custom_command(
        OUTPUT "${_EC_PLATFORM_DB_SEED}"
        COMMAND ${CMAKE_COMMAND} -E make_directory "${CMAKE_BINARY_DIR}/bin/config/seed"
        COMMAND ${Python3_EXECUTABLE} "${CMAKE_SOURCE_DIR}/scripts/seed_platform_db.py"
            --migrations-root "${_EC_MIGRATIONS_ROOT}"
            --output "${_EC_PLATFORM_DB_SEED}"
        DEPENDS "${CMAKE_SOURCE_DIR}/scripts/seed_platform_db.py"
        COMMENT "Generate config/seed/platform.db for offline L1 bootstrap"
        VERBATIM
    )
    add_custom_target(deploy_platform_db_seed DEPENDS "${_EC_PLATFORM_DB_SEED}")
    add_dependencies(daemon deploy_platform_db_seed)
elseif(TARGET daemon AND MS_EC_USE_BENTCHTOP_PACKAGES)
    message(WARNING "deploy_platform_db_seed: skip (Python3 or ${BENTCHTOP_PREFIX}/plugins/bentchtop missing)")
endif()

if(TARGET daemon)
    set(_MINGW_BIN_DIR "")
    if(MINGW OR CMAKE_CXX_COMPILER_ID STREQUAL "GNU")
        get_filename_component(_MINGW_BIN_DIR "${CMAKE_CXX_COMPILER}" DIRECTORY)
    endif()

    set(_QT_ROOT "")
    if(Qt6_DIR)
        get_filename_component(_QT_ROOT "${Qt6_DIR}/../../.." ABSOLUTE)
    endif()

    set(_STAGE_COMMANDS
        COMMAND ${CMAKE_COMMAND}
            -DDEPLOY_DIR="${CMAKE_BINARY_DIR}/bin"
            -DEC_HOST_DAEMON_EXE_NAME="${EC_HOST_DAEMON_EXE_NAME}"
            -DQT_ROOT="${_QT_ROOT}"
            -DCMAKE_SOURCE_DIR="${CMAKE_SOURCE_DIR}"
            -DCMAKE_BINARY_DIR="${CMAKE_BINARY_DIR}"
            -DQt6_DIR="${Qt6_DIR}"
            -DMINGW_BIN_DIR="${_MINGW_BIN_DIR}"
            -P "${CMAKE_SOURCE_DIR}/cmake/deploy_qt_runtime.cmake"
        COMMAND ${CMAKE_COMMAND} -E rm -rf "${_EC_PKG_DATA_DIR}"
        COMMAND ${CMAKE_COMMAND} -E make_directory "${_EC_PKG_DATA_DIR}"
        COMMAND ${CMAKE_COMMAND} -E copy_directory
            "${CMAKE_BINARY_DIR}/bin"
            "${_EC_PKG_DATA_DIR}"
    )
    list(APPEND _STAGE_COMMANDS
        COMMAND ${CMAKE_COMMAND}
            -DDATA_DIR="${_EC_PKG_DATA_DIR}"
            -DMINGW_BIN_DIR="${_MINGW_BIN_DIR}"
            -P "${CMAKE_SOURCE_DIR}/cmake/prune_package_data.cmake"
    )
    if(EXISTS "${_EC_USER_GUIDE}")
        list(APPEND _STAGE_COMMANDS
            COMMAND ${CMAKE_COMMAND} -E rm -rf "${_EC_PKG_DOCS_DIR}"
            COMMAND ${CMAKE_COMMAND} -E make_directory "${_EC_PKG_DOCS_DIR}/doc"
            COMMAND ${CMAKE_COMMAND} -E copy_if_different
                "${_EC_USER_GUIDE}"
                "${_EC_PKG_DOCS_DIR}/doc/ec-host-user-guide.md"
        )
    endif()
    if(TARGET ec_host_app_icon)
        list(APPEND _STAGE_COMMANDS
            COMMAND ${CMAKE_COMMAND} -E copy_if_different
                "${EC_HOST_APP_ICON_ICO}"
                "${CMAKE_SOURCE_DIR}/installer/config/app.ico"
        )
    endif()

    add_custom_target(stage-windows-installer
        ${_STAGE_COMMANDS}
        DEPENDS daemon
        COMMENT "Stage bin/ + Qt runtime for Windows installer (installer/packages/com.mshost.core/data)"
    )
    if(TARGET deploy_platform_db_seed)
        add_dependencies(stage-windows-installer deploy_platform_db_seed)
    endif()
    if(TARGET ec_host_app_icon)
        add_dependencies(stage-windows-installer ec_host_app_icon)
    endif()
endif()

# --- cmake --install rules (used by CPack NSIS; component avoids submodule install conflicts) ---
install(DIRECTORY "${CMAKE_BINARY_DIR}/bin/"
    DESTINATION .
    COMPONENT runtime
    USE_SOURCE_PERMISSIONS
    PATTERN "*_selftest.exe" EXCLUDE
    PATTERN "*.pdb" EXCLUDE
    PATTERN "*.dll.a" EXCLUDE
)

if(_EC_MIGRATIONS_ROOT AND EXISTS "${_EC_MIGRATIONS_ROOT}/system_settings/migrations")
    install(DIRECTORY "${_EC_MIGRATIONS_ROOT}/system_settings/migrations/"
        DESTINATION config/migrations/system_settings
        COMPONENT runtime
        FILES_MATCHING PATTERN "*.sql"
    )
    install(DIRECTORY "${_EC_MIGRATIONS_ROOT}/user_permission/migrations/"
        DESTINATION config/migrations/user_permission
        COMPONENT runtime
        FILES_MATCHING PATTERN "*.sql"
    )
    install(DIRECTORY "${_EC_MIGRATIONS_ROOT}/audit_log/migrations/"
        DESTINATION config/migrations/audit_log
        COMPONENT runtime
        FILES_MATCHING PATTERN "*.sql"
    )
endif()

if(MINGW OR CMAKE_CXX_COMPILER_ID STREQUAL "GNU")
    get_filename_component(_MINGW_BIN_INSTALL "${CMAKE_CXX_COMPILER}" DIRECTORY)
    foreach(_mingw_rt IN ITEMS libgcc_s_seh-1.dll libstdc++-6.dll libwinpthread-1.dll winpthread-1.dll)
        if(EXISTS "${_MINGW_BIN_INSTALL}/${_mingw_rt}")
            install(FILES "${_MINGW_BIN_INSTALL}/${_mingw_rt}" DESTINATION . COMPONENT runtime OPTIONAL)
        endif()
    endforeach()
endif()

set(_EC_INSTALLER_COMPONENTS runtime)
if(EXISTS "${_EC_USER_GUIDE}")
    install(FILES "${_EC_USER_GUIDE}"
        DESTINATION doc
        COMPONENT documentation
    )
    list(APPEND _EC_INSTALLER_COMPONENTS documentation)
else()
    message(WARNING "Optional documentation component skipped: ${_EC_USER_GUIDE} not found")
endif()

set(CPACK_COMPONENTS_ALL ${_EC_INSTALLER_COMPONENTS})

set(CPACK_COMPONENT_RUNTIME_DISPLAY_NAME "主程序")
set(CPACK_COMPONENT_RUNTIME_DESCRIPTION "电化学工作站主程序及全部运行时模块")
set(CPACK_COMPONENT_RUNTIME_REQUIRED TRUE)

if("documentation" IN_LIST _EC_INSTALLER_COMPONENTS)
    set(CPACK_COMPONENT_DOCUMENTATION_DISPLAY_NAME "文档")
    set(CPACK_COMPONENT_DOCUMENTATION_DESCRIPTION "用户使用说明（doc/ec-host-user-guide.md）")
    set(CPACK_COMPONENT_DOCUMENTATION_REQUIRED FALSE)
endif()

include(InstallRequiredSystemLibraries)

set(CPACK_PACKAGE_NAME "${EC_HOST_APP_NAME}")
set(CPACK_PACKAGE_VENDOR "${EC_HOST_APP_VENDOR}")
set(CPACK_PACKAGE_VERSION "${EC_HOST_APP_VERSION}")
set(CPACK_PACKAGE_DESCRIPTION_SUMMARY "Electrochemical Workstation host software")
# NSIS InstallDir = "@ROOT@\@DIRECTORY@"（CPack 模板固定用反斜杠拼接）
# ROOT 仅 $PROGRAMFILES64；DIRECTORY 为 INESA\ecws，避免 ROOT 里写 /INESA 被吞成 Program FilesINESA。
set(CPACK_NSIS_INSTALL_ROOT [==[$PROGRAMFILES64]==])
set(CPACK_PACKAGE_INSTALL_DIRECTORY [==[INESA\ecws]==])
set(CPACK_PACKAGE_FILE_NAME "ec-host-${EC_HOST_APP_VERSION}-win64")

set(_EC_LICENSE_FILE "${CMAKE_SOURCE_DIR}/installer/packages/com.mshost.core/meta/LICENSE.txt")
if(EXISTS "${_EC_LICENSE_FILE}")
    # NSIS 许可页显示中文须 UTF-8 BOM（见 CPack 文档 CPACK_RESOURCE_FILE_LICENSE）。
    set(CPACK_RESOURCE_FILE_LICENSE "${_EC_LICENSE_FILE}")
endif()

set(CPACK_GENERATOR "NSIS")
set(CPACK_NSIS_PACKAGE_NAME "${EC_HOST_APP_NAME}")
set(CPACK_NSIS_DISPLAY_NAME "${EC_HOST_APP_NAME} ${EC_HOST_APP_VERSION}")
set(CPACK_NSIS_HELP_LINK "https://www.inesa.com")
set(CPACK_NSIS_URL_INFO_ABOUT "https://www.inesa.com")
set(CPACK_NSIS_CONTACT "support@inesa.com")
set(CPACK_NSIS_MODIFY_PATH OFF)
set(CPACK_NSIS_ENABLE_UNINSTALL_BEFORE_INSTALL ON)
set(CPACK_NSIS_EXECUTABLES_DIRECTORY ".")
set(CPACK_PACKAGE_EXECUTABLES "${EC_HOST_DAEMON_EXE_NAME};${EC_HOST_APP_NAME}")
set(CPACK_CREATE_DESKTOP_LINKS "${EC_HOST_DAEMON_EXE_NAME}")
set(CPACK_NSIS_MENU_LINKS "${EC_HOST_DAEMON_EXE_NAME}.exe" "${EC_HOST_APP_NAME}")
# CPACK_CREATE_DESKTOP_LINKS gates desktop shortcuts on Install Options Field 5, but that
# page is not initialized when CPACK_NSIS_MODIFY_PATH is OFF (see CPack NSIS .onInit).
# Always create/remove the desktop shortcut. Use single quotes so CPackConfig.cmake can
# re-parse the value (nested double quotes break the string and become NSIS comments).
set(CPACK_NSIS_CREATE_ICONS_EXTRA
    "CreateShortCut '$DESKTOP\\${EC_HOST_APP_NAME}.lnk' '$INSTDIR\\${EC_HOST_DAEMON_EXE_NAME}.exe' '' '$INSTDIR\\app.ico' 0"
)
set(CPACK_NSIS_DELETE_ICONS_EXTRA
    "Delete '$DESKTOP\\${EC_HOST_APP_NAME}.lnk'"
)

if(TARGET ec_host_app_icon)
    # NSIS File on Windows requires native backslash paths (forward slashes fail).
    file(TO_NATIVE_PATH "${EC_HOST_APP_ICON_BMP}" _ec_nsis_banner)
    file(TO_NATIVE_PATH "${EC_HOST_APP_ICON_ICO}" _ec_nsis_icon)
    string(REPLACE "\\" "\\\\" _ec_nsis_banner "${_ec_nsis_banner}")
    string(REPLACE "\\" "\\\\" _ec_nsis_icon "${_ec_nsis_icon}")
    set(CPACK_PACKAGE_ICON "${_ec_nsis_banner}")
    set(CPACK_NSIS_MUI_ICON "${_ec_nsis_icon}")
    set(CPACK_NSIS_MUI_UNIICON "${_ec_nsis_icon}")
    set(CPACK_NSIS_INSTALLED_ICON_NAME "${EC_HOST_DAEMON_EXE_NAME}.exe")
endif()

include(CPack)
