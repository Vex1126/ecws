import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.RealtimeMonitor 1.0

Rectangle {
    id: root
    implicitWidth: contentRow.implicitWidth + 20
    implicitHeight: 28
    radius: 6
    border.width: 1
    border.color: root.active ? RmDialogTheme.primaryColor : RmDialogTheme.borderColor
    color: root.active ? "#0D165DFF" : (mouseArea.containsMouse ? RmDialogTheme.mutedBg : "#FFFFFF")

    property string label: ""
    property string iconName: "settings"
    property bool active: false

    signal clicked()

    RowLayout {
        id: contentRow
        anchors.centerIn: parent
        spacing: 6

        SVG {
            width: 14
            height: 14
            iconName: root.iconName
            iconColor: root.active ? RmDialogTheme.primaryColor : RmDialogTheme.fgColor
        }
        Label {
            text: root.label
            font.pixelSize: 11
            color: root.active ? RmDialogTheme.primaryColor : RmDialogTheme.fgColor
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
