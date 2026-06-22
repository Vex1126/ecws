cmake_minimum_required(VERSION 3.16)

project(qml-benchtop-package VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# 仅支持 Qt 6（本仓库不提供 Qt 5 兼容路径）；勿与 Qt5:: 目标混用。
find_package(Qt6 6.0 REQUIRED COMPONENTS Quick Core QuickControls2)

set(CMAKE_AUTOMOC ON)
qt_standard_project_setup()

option(QML_BENCHTOP_BUILD_DEMO "Build standalone qml-benchtop preview executable" OFF)

# 可复用的 QML 模块（供 mass_spectrograph 等通过 import QmlBenchtop 使用）
# 可执行体入口：demo-app/BenchtopApp.qml（模块类型名同文件名）；main.cpp loadFromModule(..., "BenchtopApp")。
add_library(qmlbenchtop SHARED
    QmlBenchtopStub.cpp
)

qt_add_qml_module(qmlbenchtop
    URI QmlBenchtop
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/QmlBenchtop"
    QML_FILES
        demo-app/BenchtopApp.qml
        qml-components/lib_data/DataStatistics.qml
        qml-components/lib_data/DigitalMeter.qml
        qml-components/lib_data/FigmaInfoBox.qml
        qml-components/lib_data/FigmaLoadingSpinner.qml
        qml-components/lib_data/FigmaParameterDisplay.qml
        qml-components/lib_data/FigmaProgressBar.qml
        qml-components/lib_data/FigmaStatusBadge.qml
        qml-components/lib_data/FigmaStatusIndicator.qml
        qml-components/lib_dialog/AppMessageBox.qml
        qml-components/lib_dialog/ContextMenu.qml
        qml-components/lib_dialog/Dialog.qml
        qml-components/lib_dialog/FigmaConfirmDialog.qml
        qml-components/lib_dialog/FigmaContextMenu.qml
        qml-components/lib_dialog/FigmaDialog.qml
        qml-components/lib_dialog/FigmaDropdownMenu.qml
        qml-components/lib_dialog/FigmaMessageBox.qml
        qml-components/lib_dialog/FigmaToast.qml
        qml-components/lib_dialog/FigmaTooltip.qml
        qml-components/lib_dialog/EmptyState.qml
        qml-components/lib_dialog/InfoBar.qml
        qml-components/lib_dialog/ProgressBar.qml
        qml-components/lib_dialog/ThemedInfoTip.qml
        qml-components/lib_filter/FigmaBatchActionBar.qml
        qml-components/lib_filter/FigmaDateRangeSelector.qml
        qml-components/lib_filter/FigmaFilterPanel.qml
        qml-components/lib_filter/FigmaSearchBar.qml
        qml-components/lib_filter/DesignCatalog.qml
        qml-components/lib_filter/FluentThemeBridge.qml
        qml-components/lib_filter/ThemeManager.qml
        qml-components/lib_filter/TouchAdapter.qml
        qml-components/lib_form/DateTimeField.qml
        qml-components/lib_form/FigmaFormButtons.qml
        qml-components/lib_form/FigmaFormGroup.qml
        qml-components/lib_form/FigmaFormLayout.qml
        qml-components/lib_form/FigmaPermissionCheckGroup.qml
        qml-components/lib_form/FormErrorLine.qml
        qml-components/lib_form/UnitTextField.qml
        qml-components/lib_form/ValidationSummary.qml
        qml-components/lib_input/Card.qml
        qml-components/lib_input/Expander.qml
        qml-components/lib_input/FigmaButton.qml
        qml-components/lib_input/FigmaCheckBox.qml
        qml-components/lib_input/FigmaComboBox.qml
        qml-components/lib_input/FigmaDatePicker.qml
        qml-components/lib_input/FigmaPathSelector.qml
        qml-components/lib_input/FigmaRadioButton.qml
        qml-components/lib_input/FigmaSlider.qml
        qml-components/lib_input/FigmaSpinBox.qml
        qml-components/lib_input/FigmaSwitch.qml
        qml-components/lib_input/FigmaTextArea.qml
        qml-components/lib_input/FigmaTextField.qml
        qml-components/lib_input/GroupBox.qml
        qml-components/lib_input/IconComponent.qml
        qml-components/lib_input/LabeledComboBox.qml
        qml-components/lib_input/NumberBox.qml
        qml-components/lib_input/ScrollViewer.qml
        qml-components/lib_input/SearchField.qml
        qml-components/lib_input/Snackbar.qml
        qml-components/lib_input/SwitchComponent.qml
        qml-components/lib_input/TextDisplay.qml
        qml-components/lib_instrument/AlarmList.qml
        qml-components/lib_instrument/AlertBar.qml
        qml-components/lib_instrument/FigmaDeviceConnectionCard.qml
        qml-components/lib_instrument/FigmaDeviceModuleCard.qml
        qml-components/lib_instrument/FigmaInstrumentStatusPanel.qml
        qml-components/lib_instrument/FigmaParameterEditor.qml
        qml-components/lib_instrument/FigmaRealtimeChartPanel.qml
        qml-components/lib_instrument/FigmaSpectrumChart.qml
        qml-components/lib_instrument/AuditLogTable.qml
        qml-components/lib_instrument/FluidSchematic.qml
        qml-components/lib_instrument/GradientProgram.qml
        qml-components/lib_instrument/InstrumentStatusGrid.qml
        qml-components/lib_instrument/IonSourceStatus.qml
        qml-components/lib_instrument/MassSpectrumView.qml
        qml-components/lib_instrument/MethodSummaryBar.qml
        qml-components/lib_instrument/PeakTable.qml
        qml-components/lib_instrument/RealTimeChart.qml
        qml-components/lib_instrument/RunControlBar.qml
        qml-components/lib_instrument/SequenceTable.qml
        qml-components/lib_instrument/VacuumMonitor.qml
        qml-components/lib_instrument/WellPlateView.qml
        qml-components/lib_nav/AppDrawer.qml
        qml-components/lib_nav/Badge.qml
        qml-components/lib_nav/FigmaCard.qml
        qml-components/lib_nav/FigmaCategoryNav.qml
        qml-components/lib_nav/FigmaCollapsiblePanel.qml
        qml-components/lib_nav/FigmaGroupBox.qml
        qml-components/lib_nav/FigmaMenuBar.qml
        qml-components/lib_nav/FigmaSplitPane.qml
        qml-components/lib_nav/FigmaTabBar.qml
        qml-components/lib_nav/FigmaToolbar.qml
        qml-components/lib_nav/BreadcrumbBar.qml
        qml-components/lib_nav/ConnectionStatusBar.qml
        qml-components/lib_nav/LoadingOverlay.qml
        qml-components/lib_nav/NavigationView.qml
        qml-components/lib_nav/PageHeader.qml
        qml-components/lib_nav/TabbedStack.qml
        qml-components/lib_table/DescriptionList.qml
        qml-components/lib_table/FigmaDataTable.qml
        qml-components/lib_table/FigmaListView.qml
        qml-components/lib_table/FigmaPagination.qml
        qml-components/lib_table/FigmaTreeView.qml
        qml-components/lib_table/Pagination.qml
        qml-components/lib_table/SimpleTreeView.qml
        qml-components/lib_table/TableView.qml
        demo-app/MainWindow.qml
        demo-app/NavigationPanel.qml
        demo-app/ComponentSearchData.qml
        demo-app/ComponentShowcase.qml
        demo-app/FigmaComponentShowcase.qml
)

set_target_properties(qmlbenchtop PROPERTIES
    AUTOMOC ON
)

if(MINGW)
    set_target_properties(qmlbenchtop PROPERTIES PREFIX "")
endif()

target_link_libraries(qmlbenchtop PRIVATE
    Qt6::Quick
    Qt6::Core
    Qt6::QuickControls2
)

if(DEFINED CMAKE_RUNTIME_OUTPUT_DIRECTORY)
    set(_QMLBENCH_DEPLOY_BIN "${CMAKE_RUNTIME_OUTPUT_DIRECTORY}")
else()
    set(_QMLBENCH_DEPLOY_BIN "${CMAKE_BINARY_DIR}/bin")
endif()

# 部署必须挂在 qmlbenchtopplugin 上：若在 qmlbenchtop POST_BUILD 里引用 qmlbenchtopplugin，
# CMake 会为后备库增加对插件目标的强依赖，与「插件 MODULE 链接后备库 SHARED」形成环，配置失败。
# 插件目标本身依赖 qmlbenchtop，在此处 POST_BUILD 拷贝不会产生环。
add_custom_command(TARGET qmlbenchtopplugin POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E make_directory "${_QMLBENCH_DEPLOY_BIN}/QmlBenchtop"
    COMMAND ${CMAKE_COMMAND} -E copy_directory
        "${CMAKE_CURRENT_BINARY_DIR}/QmlBenchtop"
        "${_QMLBENCH_DEPLOY_BIN}/QmlBenchtop"
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
        "$<TARGET_FILE:qmlbenchtopplugin>"
        "${_QMLBENCH_DEPLOY_BIN}/QmlBenchtop/$<TARGET_FILE_NAME:qmlbenchtopplugin>"
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
        "$<TARGET_FILE:qmlbenchtop>"
        "${_QMLBENCH_DEPLOY_BIN}/QmlBenchtop/$<TARGET_FILE_NAME:qmlbenchtop>"
    COMMENT "Deploy QmlBenchtop QML tree + plugin/backing DLLs beside application binaries"
)

# 独立预览程序（默认关闭，mass_spectrograph 子工程构建时无需编译）
if(QML_BENCHTOP_BUILD_DEMO)
    qt_add_executable(qml-benchtop-app
        main.cpp
        ClipboardHelper.cpp
        ClipboardHelper.h
    )

    set_target_properties(qml-benchtop-app PROPERTIES
        OUTPUT_NAME "qml-benchtop"
        MACOSX_BUNDLE_GUI_IDENTIFIER my.example.com
        MACOSX_BUNDLE_BUNDLE_VERSION ${PROJECT_VERSION}
        MACOSX_BUNDLE_SHORT_VERSION_STRING ${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR}
        MACOSX_BUNDLE TRUE
        WIN32_EXECUTABLE TRUE
    )

    target_link_libraries(qml-benchtop-app PRIVATE
        qmlbenchtop
        Qt6::Quick
        Qt6::Core
        Qt6::QuickControls2
    )

    install(TARGETS qml-benchtop-app
        BUNDLE DESTINATION .
        LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
        RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
    )
endif()

# 安装规则：DLL + QML 树 → 供预编译依赖（与 POST_BUILD 部署到 bin/QmlBenchtop 的布局一致）
include(GNUInstallDirs)

install(TARGETS qmlbenchtop
    EXPORT qml-benchtopTargets
    RUNTIME DESTINATION bin/QmlBenchtop
    LIBRARY DESTINATION lib
    ARCHIVE DESTINATION lib
)
install(TARGETS qmlbenchtopplugin
    RUNTIME DESTINATION bin/QmlBenchtop
    LIBRARY DESTINATION lib/QmlBenchtop
)
install(DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/QmlBenchtop/"
    DESTINATION bin/QmlBenchtop
    USE_SOURCE_PERMISSIONS
)
install(EXPORT qml-benchtopTargets
    FILE qml-benchtopTargets.cmake
    NAMESPACE qml-benchtop::
    DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/qml-benchtop
)

if(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/qml-benchtopConfig.cmake.in")
    include(CMakePackageConfigHelpers)
    configure_package_config_file(
        "${CMAKE_CURRENT_SOURCE_DIR}/qml-benchtopConfig.cmake.in"
        "${CMAKE_CURRENT_BINARY_DIR}/qml-benchtopConfig.cmake"
        INSTALL_DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/qml-benchtop
    )
    write_basic_package_version_file(
        "${CMAKE_CURRENT_BINARY_DIR}/qml-benchtopConfigVersion.cmake"
        VERSION ${PROJECT_VERSION}
        COMPATIBILITY SameMajorVersion
    )
    install(FILES
        "${CMAKE_CURRENT_BINARY_DIR}/qml-benchtopConfig.cmake"
        "${CMAKE_CURRENT_BINARY_DIR}/qml-benchtopConfigVersion.cmake"
        DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/qml-benchtop
    )
endif()
