cmake_minimum_required(VERSION 3.21)
project(primary_ui LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.5 REQUIRED COMPONENTS Core Qml Quick Sql)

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
    Qt6::Sql
)

target_include_directories(primary_ui PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/cpp)
set_target_properties(primary_ui PROPERTIES AUTOMOC ON AUTORCC ON AUTOUIC ON)

qt_add_qml_module(primary_ui
    URI Ms.PrimaryUI
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin/Ms/PrimaryUI"
    QML_FILES
        qml/MainView.qml
        qml/LoginView.qml
        qml/dialogs/EcExitConfirmDialog.qml
        qml/dialogs/EcAddDeviceDialog.qml
        qml/dialogs/EcDeleteDeviceConfirmDialog.qml
        qml/home/EcHomeContent.qml
        qml/home/ec/EcHomeSidebarSection.qml
        qml/home/ec/EcHomeTitleSection.qml
        qml/home/ec/EcTopNavbar.qml
        qml/home/ec/EcUserMenu.qml
        qml/home/ec/EcUserMenuRow.qml
        qml/home/ec/EcHomeModuleCard.qml
        qml/home/ec/EcHomeModuleGroup.qml
        qml/home/ec/EcHomeModuleGridSection.qml
        qml/home/ec/EcHomeDevicePanel.qml
        qml/home/ec/EcHomeRecentExperimentsPanel.qml
        qml/home/ec/EcEisModuleHost.qml
        qml/home/ec/EcEisWorkspaceShell.qml
        qml/home/ec/EcLoadingSpinner.qml
        qml/pages/device/EcDeviceInfoRow.qml
        qml/pages/device/EcDeviceSectionCard.qml
        qml/pages/device/EcDeviceManagementSidebar.qml
        qml/pages/device/EcDeviceManagementDetail.qml
        qml/pages/device/EcDeviceManagementPage.qml
)

