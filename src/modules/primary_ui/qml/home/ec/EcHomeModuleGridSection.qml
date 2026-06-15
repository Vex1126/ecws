import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

Item {
    id: root

    signal featureAction(string actionId)

    implicitHeight: groupsRow.implicitHeight

    // WorkspaceOverview.tsx 对齐：4 分组 + medium/small 卡片高度与图标
    readonly property color _quickColor: "#2F67A4"       // primary
    readonly property color _experimentColor: "#4C7FD9"  // card-blue
    readonly property color _dataColor: "#59B7BE"        // accent
    readonly property color _managementColor: "#6D7C94"  // secondary

    RowLayout {
        id: groupsRow
        anchors.fill: parent
        spacing: 24

        EcHomeModuleGroup {
            Layout.alignment: Qt.AlignTop
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            title: qsTr("快捷向导")
            accentColor: "#2F67A4"
            cards: [
                { title: qsTr("快速启动"), subtitle: "Quick Start", icon: "zap", actionId: "quick_new_experiment", color: _quickColor },
                { title: qsTr("实时监控"), subtitle: "Monitor", icon: "activity", actionId: "quick_realtime_monitor", color: _quickColor }
            ]
            columns: 2
            onCardTriggered: function(actionId) { root.featureAction(actionId) }
        }

        EcHomeModuleGroup {
            Layout.alignment: Qt.AlignTop
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            title: qsTr("实验")
            accentColor: "#4F78D2"
            cards: [
                { title: qsTr("方法库"), subtitle: "Methods", icon: "flaskConical", actionId: "acq_ms_method", color: _experimentColor },
                { title: qsTr("运行队列"), subtitle: "Queue", icon: "list", actionId: "acq_sequence", color: _experimentColor },
                { title: qsTr("全局设置"), subtitle: "Global Settings", icon: "settings", actionId: "global_settings", color: _experimentColor },
                { title: qsTr("控制动作"), subtitle: "Control", icon: "play", actionId: "acq_ms_tune", color: _experimentColor },
                { title: qsTr("实验记录"), subtitle: "Record", icon: "fileText", actionId: "exp_records", color: _experimentColor },
                { title: qsTr("宏命令"), subtitle: "Macro", icon: "code", actionId: "exp_macro", color: _experimentColor }
            ]
            columns: 2
            onCardTriggered: function(actionId) { root.featureAction(actionId) }
        }

        EcHomeModuleGroup {
            Layout.alignment: Qt.AlignTop
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            title: qsTr("数据")
            accentColor: "#62BFC5"
            cards: [
                { title: qsTr("数据文件"), subtitle: "Files", icon: "folderOpen", actionId: "proc_explorer", color: _dataColor },
                { title: qsTr("EIS仿真与拟合"), subtitle: "EIS Fitting", icon: "gitBranch", actionId: "proc_eis_fitting", color: _dataColor },
                { title: qsTr("数据处理"), subtitle: "Processing", icon: "chartColumn", actionId: "proc_quantitative", color: _dataColor },
                { title: qsTr("数据绘制"), subtitle: "Graph", icon: "chartColumn", actionId: "proc_graph", color: _dataColor }
            ]
            columns: 2
            onCardTriggered: function(actionId) { root.featureAction(actionId) }
        }

        EcHomeModuleGroup {
            Layout.alignment: Qt.AlignTop
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            title: qsTr("管理")
            accentColor: "#6D7C94"
            cardHeight: 120
            cards: [
                { title: qsTr("设备管理"), subtitle: "Device", icon: "database", actionId: "mgmt_config", color: _managementColor },
                { title: qsTr("用户管理"), subtitle: "User", icon: "users", actionId: "nav_user", color: _managementColor },
                { title: qsTr("系统设置"), subtitle: "Settings", icon: "settings", actionId: "mgmt_system", color: _managementColor },
                { title: qsTr("系统日志"), subtitle: "Logs", icon: "fileText", actionId: "nav_log", color: _managementColor },
                { title: qsTr("备份恢复"), subtitle: "Backup", icon: "hardDrive", actionId: "mgmt_backup", color: _managementColor },
                { title: qsTr("安全审计"), subtitle: "Audit", icon: "shield", actionId: "nav_audit", color: _managementColor },
                { title: qsTr("硬件测试"), subtitle: "HW Test", icon: "gauge", actionId: "nav_ops_debug", color: _managementColor },
                { title: qsTr("帮助系统"), subtitle: "Help", icon: "helpCircle", actionId: "content_help", color: _managementColor }
            ]
            columns: 2
            onCardTriggered: function(actionId) { root.featureAction(actionId) }
        }
    }
}

