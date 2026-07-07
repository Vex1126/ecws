import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.PrimaryUI 1.0

RowLayout {
    id: footerRoot
    property string cancelText: qsTr("取消")
    property string primaryText: qsTr("确定")
    property bool primaryEnabled: true
    signal cancelClicked()
    signal primaryClicked()
    Layout.fillWidth: true
    spacing: 12
    Item { Layout.fillWidth: true }
    Rectangle {
        Layout.preferredWidth: cancelLabel.implicitWidth + 48
        Layout.preferredHeight: 36
        radius: EcDialogTheme.dialogRadius
        color: cancelMouse.containsMouse ? "#EEF2F7" : EcDialogTheme.dialogBg
        border.width: 1
        border.color: EcDialogTheme.borderColor
        Label {
            id: cancelLabel
            anchors.centerIn: parent
            text: footerRoot.cancelText
            font.pixelSize: 14
            color: EcDialogTheme.fgColor
        }
        MouseArea {
            id: cancelMouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: footerRoot.cancelClicked()
        }
    }
    Rectangle {
        enabled: footerRoot.primaryEnabled
        Layout.preferredWidth: primaryLabel.implicitWidth + 48
        Layout.preferredHeight: 36
        radius: EcDialogTheme.dialogRadius
        color: primaryMouse.containsMouse ? EcDialogTheme.primaryHover : EcDialogTheme.primaryColor
        Label {
            id: primaryLabel
            anchors.centerIn: parent
            text: footerRoot.primaryText
            font.pixelSize: 14
            color: "#FFFFFF"
        }
        MouseArea {
            id: primaryMouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: footerRoot.primaryClicked()
        }
    }
}
