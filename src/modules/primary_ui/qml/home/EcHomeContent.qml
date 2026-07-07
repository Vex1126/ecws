import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.PrimaryUI 1.0

Item {
    id: root

    /// 子模块 MainView 按需 Loader 加载，避免登录进主壳时一次性 link 全部 ec.* 插件导致崩溃。
    readonly property string _moduleBaseUrl: typeof msApplicationDirUrl !== "undefined" ? msApplicationDirUrl + "Ms/" : ""
    readonly property string _globalSettingsUrl: _moduleBaseUrl + "GlobalSetting/qml/MainView.qml"
    readonly property string _methodLibraryUrl: _moduleBaseUrl + "MethodLibrary/qml/MainView.qml"
    readonly property string _ecControlUrl: _moduleBaseUrl + "ECControl/qml/MainView.qml"
    readonly property string _experimentsSeqUrl: _moduleBaseUrl + "ExperimentsSeq/qml/MainView.qml"
    readonly property string _realtimeMonitorUrl: _moduleBaseUrl + "RealtimeMonitor/qml/MainView.qml"
    readonly property string _dataProcessingUrl: _moduleBaseUrl + "DataProcessing/qml/MainView.qml"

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
        case "nav_audit": return "audit"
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
        if (actionId === "mgmt_backup") {
            showNotImplementedHint(qsTr("备份恢复"))
            return
        }
        if (actionId === "ec_control") {
            showNotImplementedHint(qsTr("控制命令"))
            return
        }
        if (actionId === "exp_records") {
            showNotImplementedHint(qsTr("实验记录"))
            return
        }

        if (actionId === "nav_ops_debug") {
            showNotImplementedHint(qsTr("硬件测试"))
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

    function _wireBackToHome(item) {
        if (!item || item.backRequested === undefined)
            return
        item.backRequested.connect(function() {
            root.currentCenterPage = "home"
        })
    }

    Connections {
        target: typeof userBackend !== "undefined" ? userBackend : null
        function onIsLoggedInChanged() {
            if (userBackend.isLoggedIn)
                root.reloadDashboardData()
        }
    }

    Timer {
        interval: 15000
        repeat: true
        running: true
        onTriggered: root.reloadDashboardData()
    }

    Component.onCompleted: {
        console.warn("[ec.PrimaryUI] EcHomeContent ready")
        root.reloadDashboardData()
    }

    /** 全应用 ec.EIS 缺失时仅告警一次（不影响首页与其它模块） */
    property bool _eisModuleWarnEmitted: false
    function warnEisModuleOnce(message) {
        if (_eisModuleWarnEmitted)
            return
        _eisModuleWarnEmitted = true
        console.warn("[ec.EIS]", message)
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
        id: aboutComponent
        AboutView { anchors.fill: parent }
    }

    Component {
        id: globalSettingsComponent
        Loader {
            anchors.fill: parent
            source: root._globalSettingsUrl
            onStatusChanged: {
                if (status === Loader.Error)
                    console.warn("[ec.PrimaryUI] GlobalSetting MainView load failed:", source)
            }
            onLoaded: root._wireBackToHome(item)
        }
    }

    Component {
        id: methodLibraryComponent
        Loader {
            anchors.fill: parent
            source: root._methodLibraryUrl
            onStatusChanged: {
                if (status === Loader.Error)
                    console.warn("[ec.PrimaryUI] MethodLibrary MainView load failed:", source)
            }
            onLoaded: {
                if (!item)
                    return
                if (item.viewMode !== undefined)
                    item.viewMode = Qt.binding(function() { return root.methodLibraryViewMode })
                root._wireBackToHome(item)
            }
        }
    }

    Component {
        id: ecControlComponent
        Loader {
            anchors.fill: parent
            source: root._ecControlUrl
            onStatusChanged: {
                if (status === Loader.Error)
                    console.warn("[ec.PrimaryUI] ECControl MainView load failed:", source)
            }
        }
    }

    Component {
        id: experimentsSeqComponent
        Loader {
            anchors.fill: parent
            source: root._experimentsSeqUrl
            onStatusChanged: {
                if (status === Loader.Error)
                    console.warn("[ec.PrimaryUI] ExperimentsSeq MainView load failed:", source)
            }
            onLoaded: root._wireBackToHome(item)
        }
    }

    Component {
        id: realtimeMonitorComponent
        Loader {
            anchors.fill: parent
            source: root._realtimeMonitorUrl
            onStatusChanged: {
                if (status === Loader.Error)
                    console.warn("[ec.PrimaryUI] RealtimeMonitor MainView load failed:", source)
            }
            onLoaded: {
                if (!item)
                    return
                root._wireBackToHome(item)
                if (item.goToSequenceRequested !== undefined) {
                    item.goToSequenceRequested.connect(function(/* channelId */) {
                        root.currentCenterPage = "experiments_seq"
                    })
                }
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
        Loader {
            anchors.fill: parent
            source: root._dataProcessingUrl
            onStatusChanged: {
                if (status === Loader.Error)
                    console.warn("[ec.PrimaryUI] DataProcessing MainView load failed:", source)
            }
            onLoaded: root._wireBackToHome(item)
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

