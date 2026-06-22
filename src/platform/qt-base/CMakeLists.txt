cmake_minimum_required(VERSION 3.16)
project(qt-base VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)

find_package(Qt6 6.5 REQUIRED COMPONENTS Core Quick QuickControls2 Network Sql Svg)

set(PDFIUM_ROOT "" CACHE PATH "Optional: PDFium tree root containing PDFiumConfig.cmake")
set(EC_HOST_PDFIUM_LOCAL_DIR "" CACHE PATH "Optional: local PDFium tree containing PDFiumConfig.cmake")
option(EC_HOST_USE_PDFIUM "Try to find/download and link PDFium for help PDF" ON)
option(EC_HOST_REQUIRE_PDFIUM "Fail configure when EC_HOST_USE_PDFIUM=ON but PDFium is not found" OFF)

set(EC_HOST_HAVE_PDFIUM OFF)
if(EC_HOST_USE_PDFIUM)
    set(INESA_APP_USE_PDFIUM ON)
    set(INESA_APP_PDFIUM_LOCAL_DIR "${EC_HOST_PDFIUM_LOCAL_DIR}")
    include("${CMAKE_CURRENT_LIST_DIR}/cmake/FetchPdfium.cmake")
    if(PDFIUM_FOUND AND INESA_APP_PDFIUM_ROOT)
        find_package(PDFium CONFIG REQUIRED PATHS "${INESA_APP_PDFIUM_ROOT}" NO_DEFAULT_PATH)
        set(EC_HOST_HAVE_PDFIUM ON)
    endif()
endif()
if(EC_HOST_REQUIRE_PDFIUM AND EC_HOST_USE_PDFIUM AND NOT EC_HOST_HAVE_PDFIUM)
    message(FATAL_ERROR
        "EC_HOST_REQUIRE_PDFIUM=ON but PDFium was not found. "
        "Set PDFIUM_ROOT, EC_HOST_PDFIUM_LOCAL_DIR, or disable EC_HOST_USE_PDFIUM.")
endif()
if(EC_HOST_HAVE_PDFIUM)
    message(STATUS "PDFium: EC_HOST_HAVE_PDFIUM=ON (help PDF viewer enabled)")
else()
    message(STATUS "PDFium: EC_HOST_HAVE_PDFIUM=OFF (help PDF placeholder only)")
endif()

set(_QT_BASE_PDF_SOURCES
    framework/src/pdfium/pdf_page_paint_item_noop.cpp
    framework/src/pdfium/pdf_page_paint_item_noop.h
    framework/src/pdfium/pdf_page_list_model.cpp
    framework/src/pdfium/pdf_page_list_model.h
    framework/src/pdfium/help_pdfium_controller_noop.cpp
    framework/src/pdfium/help_pdfium_controller_noop.h
    framework/src/pdfium/help_pdf_context.cpp
    framework/src/pdfium/help_pdf_context.h
)
if(EC_HOST_HAVE_PDFIUM)
    list(APPEND _QT_BASE_PDF_SOURCES
        framework/src/pdfium/pdfium_runtime.cpp
        framework/src/pdfium/pdfium_runtime.h
        framework/src/pdfium/pdfium_engine.cpp
        framework/src/pdfium/pdfium_engine.h
        framework/src/pdfium/pdf_page_paint_item.cpp
        framework/src/pdfium/pdf_page_paint_item.h
        framework/src/pdfium/help_pdfium_controller.cpp
        framework/src/pdfium/help_pdfium_controller.h
    )
endif()

# qt-base.dll: 核心库 + QML 模块（仅 DLL；宿主为 host-daemon 子进程 loadFromModule）
add_library(qt-base-core SHARED
    framework/src/shell/DaemonShutdownIpc.cpp
    framework/src/shell/DaemonShutdownIpc.h
    ${CMAKE_CURRENT_LIST_DIR}/../qt-daemon/config/DaemonIdentityLoader.cpp
    ${CMAKE_CURRENT_LIST_DIR}/../qt-daemon/config/DaemonIdentityLoader.h
    framework/src/i18n/AppI18n.cpp
    framework/src/welcome/BrandConfig.cpp
    framework/src/db/DatabaseConnectionConfig.cpp
    framework/src/db/DatabaseBackendFactory.cpp
    framework/src/db/backends/SqliteDatabaseBackend.cpp
    framework/src/db/DatabaseManager.cpp
    framework/src/db/sys/SysDatabase.cpp
    framework/src/db/AuthSession.cpp
    framework/src/db/PasswordHasher.cpp
    framework/src/plugins/WorkbenchModuleHost.cpp
    framework/src/plugins/WorkbenchModuleHost.h
    framework/src/bentchtop/BentchtopShellServices.cpp
    framework/src/bentchtop/BentchtopShellServices.h
    framework/src/bentchtop/EcHostFuncKeyMap.cpp
    framework/src/bentchtop/EcHostFuncKeyMap.h
    framework/src/bentchtop/EcHostSettingsKeyMap.cpp
    framework/src/bentchtop/EcHostSettingsKeyMap.h
    framework/src/bentchtop/EcHostDeviceBridge.cpp
    framework/src/bentchtop/EcHostDeviceBridge.h
    framework/src/bentchtop/EcHostL1Bridge.cpp
    framework/src/bentchtop/EcHostL1Bridge.h
    framework/src/bentchtop/EcHostBentchtopStrict.cpp
    framework/src/bentchtop/EcHostBentchtopStrict.h
    framework/src/menu/MenuCatalogModel.cpp
    framework/src/menu/MenuCatalogModel.h
    framework/src/menu/MenuJson.cpp
    framework/src/menu/MenuJson.h
    framework/src/session/IdleSessionController.cpp
    framework/src/session/HostSession.cpp
    framework/src/session/HostSession.h
    framework/src/settings/DataStoragePathChecker.cpp
    settings/db/SettingsDatabase.cpp
    settings/db/SettingsSchema.cpp
    ${_QT_BASE_PDF_SOURCES}
)
target_compile_definitions(qt-base-core PRIVATE QT_BASE_LIBRARY)
target_include_directories(qt-base-core PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/framework/src
    ${CMAKE_CURRENT_SOURCE_DIR}/log
    ${CMAKE_CURRENT_SOURCE_DIR}/framework/src/session
    ${CMAKE_CURRENT_SOURCE_DIR}/settings
    ${CMAKE_CURRENT_LIST_DIR}/../qt-daemon/config
)
target_link_libraries(qt-base-core PUBLIC
    Qt6::Core
    Qt6::Gui
    Qt6::Sql
    Qt6::Qml
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::Network
    Qt6::Svg
)
target_link_libraries(qt-base-core PRIVATE LoggerDll)
if(MS_EC_USE_BENTCHTOP_PACKAGES)
    target_compile_definitions(qt-base-core PRIVATE MS_EC_USE_BENTCHTOP_PACKAGES=1)
endif()
include("${CMAKE_SOURCE_DIR}/cmake/EcHostLinkBentchtop.cmake")
ec_host_link_bentchtop_shell(qt-base-core)
if(TARGET qmlbenchtop)
    target_link_libraries(qt-base-core PRIVATE qmlbenchtop)
endif()
if(EC_HOST_HAVE_PDFIUM)
    if(WIN32 AND NOT MSVC)
        if(TARGET pdfium)
            get_target_property(_pdfium_dll_for_link pdfium IMPORTED_LOCATION)
        else()
            set(_pdfium_dll_for_link "")
        endif()
        if(NOT _pdfium_dll_for_link OR _pdfium_dll_for_link STREQUAL "IMPORTED_LOCATION-NOTFOUND")
            if(DEFINED INESA_APP_PDFIUM_ROOT AND EXISTS "${INESA_APP_PDFIUM_ROOT}/bin/pdfium.dll")
                set(_pdfium_dll_for_link "${INESA_APP_PDFIUM_ROOT}/bin/pdfium.dll")
            endif()
        endif()
        if(_pdfium_dll_for_link AND NOT _pdfium_dll_for_link STREQUAL "IMPORTED_LOCATION-NOTFOUND")
            target_link_libraries(qt-base-core PRIVATE "${_pdfium_dll_for_link}")
        else()
            message(WARNING "PDFium: MinGW link via pdfium.dll failed; help PDF viewer disabled at link time")
        endif()
    else()
        target_link_libraries(qt-base-core PRIVATE pdfium)
    endif()
    target_compile_definitions(qt-base-core PRIVATE EC_HOST_HAVE_PDFIUM=1)
    if(DEFINED INESA_APP_PDFIUM_ROOT)
        if(EXISTS "${INESA_APP_PDFIUM_ROOT}/include/fpdfview.h")
            target_include_directories(qt-base-core PRIVATE "${INESA_APP_PDFIUM_ROOT}/include")
        elseif(EXISTS "${INESA_APP_PDFIUM_ROOT}/fpdfview.h")
            target_include_directories(qt-base-core PRIVATE "${INESA_APP_PDFIUM_ROOT}")
        endif()
    endif()
    if(TARGET pdfium)
        get_target_property(_pdf_iface_includes pdfium INTERFACE_INCLUDE_DIRECTORIES)
        if(_pdf_iface_includes AND NOT _pdf_iface_includes STREQUAL "INTERFACE_INCLUDE_DIRECTORIES-NOTFOUND")
            target_include_directories(qt-base-core PRIVATE "${_pdf_iface_includes}")
        endif()
    endif()
endif()
set_target_properties(qt-base-core PROPERTIES
    OUTPUT_NAME "qt-base"
    AUTOMOC ON
)

# MinGW 默认会加 lib 前缀，与配置中的 qt-base.dll 及子进程加载约定一致
if(MINGW)
    set_target_properties(qt-base-core PROPERTIES PREFIX "")
endif()

set_target_properties(qt-base-core PROPERTIES AUTOMOC ON)

set_source_files_properties(
    framework/qml/Theme.qml
    framework/qml/AppRoutes.qml
    PROPERTIES QT_QML_SINGLETON_TYPE TRUE
)

qt_add_qml_module(qt-base-core
    URI qtbase
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/qtbase"
    QML_FILES
        framework/qml/Theme.qml
        framework/qml/AppRoutes.qml
        framework/qml/Main.qml
        framework/qml/ChangePasswordDialog.qml
        framework/qml/WelcomeView.qml
        framework/qml/LoginView.qml
        framework/qml/help/AboutView.qml
        framework/qml/help/HelpPdfPanel.qml
        framework/qml/help/LicenseManagementView.qml
        framework/qml/help/ProcessManagementView.qml
        framework/qml/help/OpsDebugView.qml
        framework/qml/components/img/SVG.qml
        framework/qml/components/TopNavBar.qml
        framework/qml/components/SecondaryNavBar.qml
        framework/qml/components/SideBar.qml
        framework/qml/components/SideBarToolTip.qml
        framework/qml/components/StatusBar.qml
        framework/qml/components/SessionStatusBar.qml
        framework/qml/components/DeviceDetailDialog.qml
        framework/qml/components/dialog/DialogWindow.qml
        framework/qml/components/dialog/DraggableDialogWindow.qml
        framework/qml/components/dialog/TipsDialogPanel.qml
        framework/qml/components/dialog/TipsDialog.qml
        framework/qml/components/form/FormTextField.qml
        framework/qml/components/form/FormComboBox.qml
        framework/qml/components/form/CustomComboBox.qml
        framework/qml/components/form/IconButton.qml
        framework/qml/components/DeviceDetailParamRow.qml
        framework/qml/components/DeviceDetailSectionHeader.qml
        framework/qml/components/common/UiActionButton.qml
        framework/qml/components/common/UiStatusCard.qml
        framework/qml/components/chrome/ChromeTabStrip.qml
        framework/qml/components/chrome/InesaWindowChromeControl.qml
        framework/qml/components/chrome/InesaWindowTitleBar.qml
        framework/qml/home/InesaFeatureCardPrimary.qml
        framework/qml/home/InesaFeatureCardManagement.qml
        framework/qml/home/InesaDeviceStatusCard.qml
        framework/qml/home/InesaNotificationCenter.qml
        framework/qml/home/InesaHomeContent.qml
        framework/qml/home/InesaHomeWorkspace.qml
        framework/qml/home/InesaWorkTabContent.qml
        framework/qml/home/InesaQuantitativeWorkTab.qml
        framework/qml/home/InesaTuneCalibWorkTab.qml
        framework/qml/home/InesaProjectMgmtWorkTab.qml
        framework/qml/home/InesaMethodMgmtWorkTab.qml
        framework/qml/home/InesaAcquireBatchWorkTab.qml
        framework/qml/home/InesaSequenceWorkTab.qml
        framework/qml/home/InesaQuickNewProjectDialog.qml
        framework/qml/shared/HomeSharedState.js
        user/qml/views/UserManagementView.qml
        user/qml/views/RoleManagementView.qml
        settings/qml/SystemSettingsView.qml
        settings/qml/InstrumentCommConfig.qml
        settings/qml/DataStorageConfig.qml
        settings/qml/LogConfig.qml
        settings/qml/LoginConfig.qml
        settings/qml/InterfaceConfig.qml
        settings/qml/UnitsFormatConfig.qml
        settings/qml/AdvancedConfig.qml
        settings/qml/CloudPlatformConfig.qml
        user/qml/views/usermanagement/DetailPanel.qml
        user/qml/views/usermanagement/UserManagementTabContent.qml
        user/qml/views/usermanagement/RoleManagementTabContent.qml
        user/qml/models/UserManagementData.qml
        user/qml/models/RoleManagementData.qml
        user/qml/views/FunctionManagementView.qml
        audit/qml/SecurityAuditView.qml
        log/qml/SystemLogsView.qml
    RESOURCES
        framework/qml/assets/welcome_icon.png
        framework/qml/assets/login_icon.png
    SOURCES
        log/LogViewerModel.cpp
        log/LogViewerModel.h
)

add_custom_command(TARGET qt-base-core POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy_directory
        "${CMAKE_CURRENT_BINARY_DIR}/qtbase"
        "${CMAKE_BINARY_DIR}/bin/qtbase"
    COMMAND ${CMAKE_COMMAND} -E copy_directory
        "${CMAKE_CURRENT_SOURCE_DIR}/config"
        "${CMAKE_BINARY_DIR}/bin/config"
    COMMAND ${CMAKE_COMMAND} -E make_directory "${CMAKE_BINARY_DIR}/bin/config/database"
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
        "${CMAKE_CURRENT_SOURCE_DIR}/config/database/database_config.json"
        "${CMAKE_BINARY_DIR}/bin/config/database/database_config.json"
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
        "${CMAKE_CURRENT_LIST_DIR}/../qt-log/config/logger.conf"
        "${CMAKE_BINARY_DIR}/bin/config/logger.conf"
    COMMENT "Deploy qtbase QML tree, config, and logger.conf to bin"
)

set(_EC_HOST_HELP_PDF_SRC "${CMAKE_SOURCE_DIR}/report/电化学：第2版 (卡尔·H.哈曼) (Z-Library).pdf")
if(EXISTS "${_EC_HOST_HELP_PDF_SRC}")
    add_custom_command(TARGET qt-base-core POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E make_directory "${CMAKE_BINARY_DIR}/bin/report"
        COMMAND ${CMAKE_COMMAND} -Dsrc="${_EC_HOST_HELP_PDF_SRC}"
            -Ddst="${CMAKE_BINARY_DIR}/bin/report/ec-host-help.pdf"
            -P "${CMAKE_SOURCE_DIR}/cmake/ec_host_copy_file.cmake"
        COMMENT "Deploy help PDF to bin/report/ec-host-help.pdf"
    )
else()
    message(WARNING "Help PDF not found at ${_EC_HOST_HELP_PDF_SRC}; help viewer will show load error until file is deployed")
endif()

if(EC_HOST_HAVE_PDFIUM)
    set(_pdfium_post_lib "")
    if(TARGET pdfium)
        get_target_property(_pdfium_post_lib pdfium IMPORTED_LOCATION)
    elseif(DEFINED INESA_APP_PDFIUM_ROOT AND EXISTS "${INESA_APP_PDFIUM_ROOT}/bin/pdfium.dll")
        set(_pdfium_post_lib "${INESA_APP_PDFIUM_ROOT}/bin/pdfium.dll")
    endif()
    if(_pdfium_post_lib AND NOT _pdfium_post_lib STREQUAL "IMPORTED_LOCATION-NOTFOUND")
        add_custom_command(TARGET qt-base-core POST_BUILD
            COMMAND ${CMAKE_COMMAND} -E copy_if_different
                "${_pdfium_post_lib}"
                "${CMAKE_BINARY_DIR}/bin/"
            COMMENT "Copy PDFium shared library next to runtime bin"
        )
    endif()
endif()

# LoginView/WelcomeView 等 import QmlBenchtop：插件 DLL 必须与 bin/QmlBenchtop/qmldir 同目录（仅 copy QML 目录不够）。
if(TARGET qmlbenchtopplugin AND TARGET qmlbenchtop)
    add_custom_command(TARGET qt-base-core POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E make_directory "${CMAKE_BINARY_DIR}/bin/QmlBenchtop"
        COMMAND ${CMAKE_COMMAND} -E copy_if_different
            "$<TARGET_FILE:qmlbenchtopplugin>"
            "${CMAKE_BINARY_DIR}/bin/QmlBenchtop/$<TARGET_FILE_NAME:qmlbenchtopplugin>"
        COMMAND ${CMAKE_COMMAND} -E copy_if_different
            "$<TARGET_FILE:qmlbenchtop>"
            "${CMAKE_BINARY_DIR}/bin/QmlBenchtop/$<TARGET_FILE_NAME:qmlbenchtop>"
        COMMENT "Deploy QmlBenchtop plugin DLLs next to qmldir (recovery if qmlbenchtop target not rebuilt)"
    )
endif()

include("${CMAKE_SOURCE_DIR}/cmake/EcHostDeployBentchtop.cmake")
ec_host_deploy_bentchtop_for_target(qt-base-core)
