cmake_minimum_required(VERSION 3.21)
project(primary_ui LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.5 REQUIRED COMPONENTS Core Qml Quick)

add_library(primary_ui SHARED
    cpp/Plugin.cpp
    cpp/Plugin.h
    cpp/EcDeviceManagementStore.cpp
    cpp/EcDeviceManagementStore.h
)

target_link_libraries(primary_ui PRIVATE
    Qt6::Core
    Qt6::Qml
    Qt6::Quick
)

if(TARGET qt-base-core)
    target_link_libraries(primary_ui PRIVATE qt-base-core)
    add_dependencies(primary_ui qt-base-core)
endif()

target_include_directories(primary_ui PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/cpp)
set_target_properties(primary_ui PROPERTIES AUTOMOC ON AUTORCC ON AUTOUIC ON)
set_property(TARGET primary_ui PROPERTY AUTOMOC_COMPILER_PREDEFINES OFF)

set_source_files_properties(qml/shared/EcDialogTheme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(primary_ui
    URI Ms.PrimaryUI
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin/Ms/PrimaryUI"
    QML_FILES
        qml/MainView.qml
        qml/LoginView.qml
        qml/shared/EcDialogTheme.qml
        qml/shared/EcDialogFooter.qml
        qml/home/EcHomeContent.qml
        qml/workspace/home/EcHomeSidebarSection.qml
        qml/workspace/home/EcHomeTitleSection.qml
        qml/workspace/home/EcTopNavbar.qml
        qml/workspace/home/EcWindowChromeControl.qml
        qml/workspace/home/EcUserMenu.qml
        qml/workspace/home/EcUserMenuRow.qml
        qml/workspace/home/EcHomeModuleCard.qml
        qml/workspace/home/EcHomeModuleGroup.qml
        qml/workspace/home/EcHomeModuleGridSection.qml
        qml/workspace/home/EcHomeDevicePanel.qml
        qml/workspace/home/EcHomeRecentExperimentsPanel.qml
        qml/workspace/home/EcEisModuleHost.qml
        qml/workspace/home/EcEisWorkspaceShell.qml
        qml/workspace/home/EcLoadingSpinner.qml
        qml/workspace/device/EcDeviceInfoRow.qml
        qml/workspace/device/EcDeviceSectionCard.qml
        qml/workspace/device/EcDeviceManagementSidebar.qml
        qml/workspace/device/EcDeviceManagementDetail.qml
        qml/workspace/device/EcDeviceManagementPage.qml
        qml/dialogs/EcExitConfirmDialog.qml
        qml/dialogs/confirm/EcExitConfirmDialog.qml
        qml/dialogs/confirm/EcDeleteDeviceConfirmDialog.qml
        qml/dialogs/device/EcAddDeviceDialog.qml
        qml/pages/UserManagementPage.qml
        qml/pages/SystemSettingsPage.qml
        qml/pages/AuditLogPage.qml
        qml/pages/SystemLogPage.qml
)

if(TARGET primary_uiplugin)
    set_property(TARGET primary_uiplugin PROPERTY AUTOMOC_COMPILER_PREDEFINES OFF)
    add_custom_command(TARGET primary_uiplugin POST_BUILD
        COMMAND ${CMAKE_COMMAND}
            -DMODULE_DIR="${CMAKE_BINARY_DIR}/bin/Ms/PrimaryUI"
            -P "${CMAKE_SOURCE_DIR}/cmake/fix_ms_qml_module_prefer.cmake"
        COMMENT "Patch PrimaryUI qmldir to prefer deployed QML files"
    )
endif()

if(MS_EC_USE_BENTCHTOP_PACKAGES)
    target_compile_definitions(primary_ui PRIVATE MS_EC_USE_BENTCHTOP_PACKAGES=1)
    include("${CMAKE_SOURCE_DIR}/cmake/EcHostLinkBentchtop.cmake")
    ec_host_link_bentchtop_shell_includes(primary_ui)
    foreach(_platform_qml_target IN ITEMS
        bentchtop_platform_theme
        bentchtop_platform_pages)
        if(TARGET ${_platform_qml_target})
            target_link_libraries(primary_ui PRIVATE ${_platform_qml_target})
        endif()
    endforeach()
endif()
