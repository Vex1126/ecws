import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.ExperimentsSeq 1.0

ColumnLayout {
    id: root

    property var host
    property string channelLabel: "1"

    signal accepted()

    property alias nameField: nameField

    Layout.fillWidth: true
    spacing: 0

    Label {
        Layout.bottomMargin: 8
        text: qsTr("序列名称")
        font.pixelSize: 14
        color: host ? host.fgColor : EsDialogTheme.fgColor
    }

    TextField {
        id: nameField
        Layout.fillWidth: true
        placeholderText: qsTr("请输入序列名称")
        font.pixelSize: 14
        color: host ? host.fgColor : EsDialogTheme.fgColor
        padding: 8
        leftPadding: 16
        rightPadding: 16
        selectByMouse: true

        background: Rectangle {
            radius: EsDialogTheme.dialogRadius
            border.width: 1
            border.color: nameField.activeFocus
                ? (host ? host.primaryColor : EsDialogTheme.primaryColor)
                : (host ? host.borderColor : EsDialogTheme.borderColor)
            color: EsDialogTheme.dialogBg
        }

        onAccepted: root.accepted()
    }

    Label {
        Layout.topMargin: 6
        text: qsTr("在通道 %1 上创建新的实验序列").arg(root.channelLabel)
        font.pixelSize: 12
        color: host ? host.mutedColor : EsDialogTheme.mutedColor
    }
}
