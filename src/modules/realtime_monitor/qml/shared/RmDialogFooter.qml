import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Ms.RealtimeMonitor 1.0

RowLayout {
    id: footerRoot
    property string cancelText: qsTr("取消")
    property string primaryText: ""
    property bool primaryVisible: primaryText.length > 0
    property bool primaryEnabled: true
    property color primaryColor: RmDialogTheme.primaryColor
    signal cancelClicked()
    signal primaryClicked()
    Layout.fillWidth: true
    Layout.leftMargin: 24
    Layout.rightMargin: 24
    Layout.topMargin: 16
    Layout.bottomMargin: 16
    spacing: 12
    Item { Layout.fillWidth: true }
    Rectangle {
        Layout.preferredHeight: 36
        Layout.preferredWidth: cancelLabel.implicitWidth + 48
        radius: RmDialogTheme.dialogRadius
        color: cancelMouse.containsMouse ? RmDialogTheme.mutedBg : RmDialogTheme.dialogBg
        border.width: 1
        border.color: RmDialogTheme.borderColor
        Label {
            id: cancelLabel
            anchors.centerIn: parent
            text: footerRoot.cancelText
            font.pixelSize: 14
            color: RmDialogTheme.fgColor
        }
        MouseArea {
            id: cancelMouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: footerRoot.cancelClicked()
        }
    }
    Rectangle {
        visible: footerRoot.primaryVisible
        enabled: footerRoot.primaryEnabled
        opacity: enabled ? 1 : 0.5
        Layout.preferredHeight: 36
        Layout.preferredWidth: primaryLabel.implicitWidth + 48
        radius: RmDialogTheme.dialogRadius
        color: primaryMouse.containsMouse ? RmDialogTheme.primaryHover : footerRoot.primaryColor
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
            hoverEnabled: footerRoot.primaryEnabled
            onClicked: if (footerRoot.primaryEnabled) footerRoot.primaryClicked()
        }
    }
}
