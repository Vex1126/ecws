import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.GlobalSetting 1.0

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
        radius: GsDialogTheme.dialogRadius
        color: cancelMouse.containsMouse ? GsDialogTheme.mutedBg : GsDialogTheme.dialogBg
        border.width: 1
        border.color: GsDialogTheme.borderColor

        Label {
            id: cancelLabel
            anchors.centerIn: parent
            text: footerRoot.cancelText
            font.pixelSize: 14
            color: GsDialogTheme.fgColor
        }

        MouseArea {
            id: cancelMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: footerRoot.cancelClicked()
        }
    }

    Rectangle {
        enabled: footerRoot.primaryEnabled
        Layout.preferredWidth: primaryLabel.implicitWidth + 48
        Layout.preferredHeight: 36
        radius: GsDialogTheme.dialogRadius
        color: primaryMouse.containsMouse ? GsDialogTheme.primaryHover : GsDialogTheme.primaryColor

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
            cursorShape: Qt.PointingHandCursor
            onClicked: footerRoot.primaryClicked()
        }
    }
}
