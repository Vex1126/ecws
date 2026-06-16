import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.RealtimeMonitor 1.0

Item {
    id: headerRoot
    property string title: ""
    property string subtitle: ""
    signal closeClicked()
    Layout.fillWidth: true
    Layout.preferredHeight: subtitle.length > 0 ? 52 : 44
    Layout.leftMargin: 24
    Layout.rightMargin: 24
    Layout.topMargin: 16
    Layout.bottomMargin: 16
    ColumnLayout {
        anchors.left: parent.left
        anchors.right: closeBtn.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        Label {
            Layout.fillWidth: true
            text: headerRoot.title
            font.pixelSize: 18
            font.weight: Font.Medium
            color: RmDialogTheme.fgColor
        }
        Label {
            Layout.fillWidth: true
            visible: headerRoot.subtitle.length > 0
            text: headerRoot.subtitle
            font.pixelSize: 14
            color: RmDialogTheme.mutedColor
        }
    }
    Rectangle {
        id: closeBtn
        anchors.right: parent.right
        anchors.top: parent.top
        width: 36
        height: 36
        radius: RmDialogTheme.dialogRadius
        color: closeMouse.containsMouse ? RmDialogTheme.mutedBg : "transparent"
        SVG {
            anchors.centerIn: parent
            width: 20
            height: 20
            iconName: "close"
            iconColor: RmDialogTheme.mutedColor
            strokeWidth: RmDialogTheme.iconStrokeWidth
        }
        MouseArea {
            id: closeMouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: headerRoot.closeClicked()
        }
    }
}
