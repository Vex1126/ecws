import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import qtbase
import Bentchtop.Theme 1.0
import Bentchtop.Pages 1.0 as PlatformPages

Item {
    id: root
    anchors.fill: parent
    property bool showTitleBar: true

    readonly property string operatorDisplayName: userBackend.currentUser.length > 0
                                                   ? userBackend.currentUser
                                                   : qsTr("管理员")

    Component.onCompleted: systemLogBackend.refreshLogs()

    Rectangle {
        anchors.fill: parent
        color: Theme.sysLogPageBackground
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        PlatformPages.ModulePageHeader {
            Layout.fillWidth: true
            visible: root.showTitleBar
            showIcon: false
            title: qsTr("系统日志")
            subtitle: qsTr("System Log")
            operatorName: root.operatorDisplayName
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Metrics.sysLogListPaddingH
            Layout.rightMargin: Metrics.sysLogListPaddingH
            Layout.topMargin: Metrics.spacingSm
            spacing: Metrics.spacingSm

            Button {
                text: qsTr("刷新")
                onClicked: systemLogBackend.refreshLogs()
            }

            Button {
                text: qsTr("导出")
                onClicked: systemLogBackend.exportLogs()
            }

            Button {
                text: qsTr("清空")
                onClicked: clearConfirmDialog.open()
            }

            Item { Layout.fillWidth: true }
        }

        PlatformPages.SystemLogFilterBar {
            Layout.fillWidth: true
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: Metrics.sysLogListPaddingH
            Layout.rightMargin: Metrics.sysLogListPaddingH
            Layout.topMargin: Metrics.sysLogListPaddingV
            Layout.bottomMargin: Metrics.sysLogListPaddingV

            PlatformPages.SystemLogListView {
                anchors.fill: parent
            }
        }

        PlatformPages.SystemLogPageFooter {
            Layout.fillWidth: true
        }
    }

    FileDialog {
        id: exportFileDialog
        title: qsTr("导出系统日志")
        fileMode: FileDialog.SaveFile
        defaultSuffix: "csv"
        nameFilters: [qsTr("CSV 文件 (*.csv)")]
        onAccepted: {
            const url = selectedFile.toString()
            const path = url.startsWith("file://") ? decodeURIComponent(url.slice(7)) : url
            systemLogBackend.exportLogsToFile(path)
        }
    }

    Connections {
        target: systemLogBackend
        function onExportRequested() {
            exportFileDialog.open()
        }
    }

    TipsDialog {
        id: clearConfirmDialog
        title: qsTr("清空系统日志")
        message: qsTr("确定要清空所有系统日志吗？")
        detailText: qsTr("此操作不可恢复。")
        showCancel: true
        confirmText: qsTr("清空")
        cancelText: qsTr("取消")
        onConfirmed: systemLogBackend.clearLogs()
    }
}
