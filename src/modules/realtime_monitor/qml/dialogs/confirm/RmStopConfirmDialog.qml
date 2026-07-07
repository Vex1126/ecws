import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.RealtimeMonitor 1.0

Popup {
    id: root

    property var host
    property int channelNumber: 1

    signal terminateRequested()

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 0
    width: Math.min(420, (parent ? parent.width : 420) - 80)
    anchors.centerIn: Overlay.overlay

    background: Rectangle {
        radius: RmDialogTheme.dialogRadius
        color: RmDialogTheme.dialogBg
        border.width: 1
        border.color: RmDialogTheme.borderColor
    }

    contentItem: ColumnLayout {
        spacing: 0

        RmDialogHeader {
            title: qsTr("终止序列")
            onCloseClicked: root.close()
        }

        RmDialogSeparator {}

        Label {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.topMargin: 16
            Layout.bottomMargin: 8
            text: qsTr("确认终止通道 %1 的实验序列？当前步骤数据将不被保存。").arg(root.channelNumber)
            wrapMode: Text.WordWrap
            font.pixelSize: 14
            color: RmDialogTheme.fgColor
        }

        RmDialogSeparator {}

        RmDialogFooter {
            primaryText: qsTr("终止")
            primaryColor: RmDialogTheme.dangerColor
            onCancelClicked: root.close()
            onPrimaryClicked: {
                root.terminateRequested()
                root.close()
            }
        }
    }
}
