import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.PrimaryUI 1.0
import Ms.GlobalSetting 1.0 as GlobalSetting
import Ms.MethodLibrary 1.0 as MethodLibrary
import Ms.ExperimentsSeq 1.0 as ExperimentsSeq
import Ms.RealtimeMonitor 1.0 as RealtimeMonitor
import Ms.DataProcessing 1.0 as DataProcessing
import Ms.ECControl 1.0 as ECControl
import QmlBenchtop 1.0

Item {
    id: root

    signal featureAction(string actionId)
    property var deviceRows: []
    property bool sidebarCollapsed: false
    property string currentCenterPage: "home"
    property string methodLibraryViewMode: "all"
    readonly property int onlineDeviceCount: {
        var count = 0
        for (var i = 0; i < deviceRows.length; ++i) {
            if (String(deviceRows[i].status) === "online")
                count++
        }
        return count
    }
    readonly property int totalActiveChannels: {
        var total = 0
        for (var i = 0; i < deviceRows.length; ++i)
            total += Number(deviceRows[i].active_channels || 0)
        return total
    }

    function reloadDashboardData() {
        if (typeof databaseManager === "undefined" || !databaseManager)
            return
        if (typeof databaseManager.queryEcHomeDevices === "function")
            deviceRows = databaseManager.queryEcHomeDevices(4)
    }

    function centerPageForAction(actionId) {
        switch (actionId) {
        case "mgmt_config": return "device_mgmt"
        case "nav_user": return "user_mgmt"
        case "mgmt_system": return "settings"
        case "nav_log": return "log"
        case "mgmt_backup": return "settings"
        case "nav_audit": return "audit"
        case "nav_ops_debug": return "ops_debug"
        case "content_help": return "about"
        case "proc_eis_fitting": return "eis_workspace"
        case "proc_explorer": return "data_processing"
        case "proc_quantitative": return "data_processing"
        case "global_settings": return "global_settings"
        case "acq_ms_method":
            methodLibraryViewMode = "all"
            return "method_library"
        case "acq_sequence": return "experiments_seq"
        case "quick_realtime_monitor": return "realtime_monitor"
        case "acq_ms_tune":
            return "ec_control"
        default: return ""
        }
    }

    function showNotImplementedHint(featureLabel) {
        notImplementedDialog.title = qsTr("提示")
        notImplementedDialog.type = "info"
        notImplementedDialog.message = qsTr("「%1」功能暂未实现，敬请期待。").arg(featureLabel)
        notImplementedDialog.detailText = ""
        notImplementedDialog.open()
    }

    function handleHomeAction(actionId) {
        if (actionId === "ec_control") {
            showNotImplementedHint(qsTr("控制命令"))
            return
        }
        if (actionId === "exp_records") {
            showNotImplementedHint(qsTr("实验记录"))
            return
        }
        if (actionId === "exp_macro") {
            showNotImplementedHint(qsTr("宏命令"))
            return
        }
        var page = centerPageForAction(actionId)
        if (page.length > 0) {
            currentCenterPage = page
            return
        }
        featureAction(actionId)
    }

    function returnToLoginScreen() {
        var w = ApplicationWindow.window
        if (w && typeof w.returnToLoginScreen === "function")
            w.returnToLoginScreen()
    }

    Connections {
        target: typeof databaseManager !== "undefined" ? databaseManager : null
        function onSessionChanged() {
            root.reloadDashboardData()
        }
    }

    Timer {
        interval: 15000
        repeat: true
        running: true
        onTriggered: root.reloadDashboardData()
    }

    Component.onCompleted: root.reloadDashboardData()

    /** 全应用 Ms.EIS 缺失时仅告警一次（不影响首页与其它模块） */
    property bool _eisModuleWarnEmitted: false
    function warnEisModuleOnce(message) {
        if (_eisModuleWarnEmitted)
            return
        _eisModuleWarnEmitted = true
        console.warn("[Ms.EIS]", message)
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        EcTopNavbar {
            Layout.fillWidth: true
            onNavigateHomeRequested: {
                root.currentCenterPage = "home"
                sidebarSection.activeIndex = -1
            }
            onNavigateToSequenceRequested: root.currentCenterPage = "realtime_monitor"
            onSettingsClicked: root.featureAction("mgmt_system")
            onAccountSettingsClicked: root.featureAction("content_change_password")
            onLogoutClicked: root.returnToLoginScreen()
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            EcHomeSidebarSection {
                id: sidebarSection
                Layout.fillHeight: true
                Layout.preferredWidth: sidebarCollapsed ? 64 : 224
                onlineDevices: root.onlineDeviceCount
                totalDevices: root.deviceRows.length
                activeChannels: root.totalActiveChannels
                onActionTriggered: function(actionId) { root.handleHomeAction(actionId) }
                collapsed: root.sidebarCollapsed
                onToggleRequested: root.sidebarCollapsed = !root.sidebarCollapsed
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: Theme.inesaHomeContentBg

                Loader {
                    anchors.fill: parent
                    sourceComponent: {
                        switch (root.currentCenterPage) {
                        case "device_mgmt": return deviceMgmtComponent
                        case "user_mgmt": return userMgmtComponent
                        case "settings": return settingsComponent
                        case "log": return logComponent
                        case "audit": return auditComponent
                        case "ops_debug": return opsDebugComponent
                        case "about": return aboutComponent
                        case "eis_workspace": return eisWorkspaceComponent
                        case "global_settings": return globalSettingsComponent
                        case "method_library": return methodLibraryComponent
                        case "ec_control": return ecControlComponent
                        case "experiments_seq": return experimentsSeqComponent
                        case "realtime_monitor": return realtimeMonitorComponent
                        case "data_processing": return dataProcessingComponent
                        default: return dashboardComponent
                        }
                    }
                }
            }
        }
    }

    Component {
        id: deviceMgmtComponent

        EcDeviceManagementPage {
            anchors.fill: parent
            onFeatureAction: function(actionId) { root.featureAction(actionId) }
        }
    }

    Component {
        id: userMgmtComponent

        UserManagementPage {
            anchors.fill: parent
            showTitleBar: false
        }
    }

    Component {
        id: settingsComponent
        SystemSettingsPage {
            anchors.fill: parent
            showTitleBar: false
        }
    }

    Component {
        id: logComponent
        SystemLogPage {
            anchors.fill: parent
            showTitleBar: false
        }
    }

    Component {
        id: auditComponent
        AuditLogPage {
            anchors.fill: parent
            showTitleBar: false
        }
    }

    Component {
        id: opsDebugComponent
        OpsDebugView { anchors.fill: parent }
    }

    Component {
        id: aboutComponent
        AboutView { anchors.fill: parent }
    }

    Component {
        id: globalSettingsComponent

        GlobalSetting.MainView {
            anchors.fill: parent
            onBackRequested: root.currentCenterPage = "home"
        }
    }

    Component {
        id: methodLibraryComponent

        MethodLibrary.MainView {
            anchors.fill: parent
            viewMode: root.methodLibraryViewMode
            onBackRequested: root.currentCenterPage = "home"
        }
    }

    Component {
        id: ecControlComponent

        ECControl.MainView {
            anchors.fill: parent
        }
    }

    Component {
        id: experimentsSeqComponent

        ExperimentsSeq.MainView {
            anchors.fill: parent
            onBackRequested: root.currentCenterPage = "home"
        }
    }

    Component {
        id: realtimeMonitorComponent

        RealtimeMonitor.MainView {
            anchors.fill: parent
            onBackRequested: root.currentCenterPage = "home"
            onGoToSequenceRequested: function(channelId) {
                ExperimentsSeq.ExperimentSequenceStore.activeChannel = channelId
                root.currentCenterPage = "experiments_seq"
            }
        }
    }

    Component {
        id: eisWorkspaceComponent
        EcEisModuleHost {
            anchors.fill: parent
            warnOnce: root.warnEisModuleOnce
        }
    }

    Component {
        id: dataProcessingComponent

        DataProcessing.MainView {
            anchors.fill: parent
            onBackRequested: root.currentCenterPage = "home"
        }
    }

    Component {
        id: dashboardComponent

        Flickable {
            id: bodyFlick
            anchors.fill: parent
            anchors.margins: 24
            clip: true
            contentWidth: width
            contentHeight: bodyColumn.implicitHeight + 24
            boundsBehavior: Flickable.StopAtBounds

            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
            }

            Column {
                id: bodyColumn
                width: bodyFlick.width
                spacing: 24

                EcHomeTitleSection {
                    width: parent.width
                }

                EcHomeModuleGridSection {
                    width: parent.width
                    onFeatureAction: function(actionId) { root.handleHomeAction(actionId) }
                }
            }
        }
    }

    TipsDialog {
        id: notImplementedDialog
        showCancel: false
        confirmText: qsTr("知道了")
        dialogWidth: 440
    }
}

