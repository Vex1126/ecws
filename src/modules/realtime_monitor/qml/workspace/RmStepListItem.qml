import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.RealtimeMonitor 1.0

Rectangle {
    id: root
    height: 48
    color: mouseArea.containsMouse ? "#0D165DFF" : (selected ? "#0D165DFF" : "transparent")
    border.width: 0

    property var step: ({})
    property bool selected: false
    property bool isCurrent: false
    property bool isDone: false

    readonly property color fgColor: RmDialogTheme.fgColor
    readonly property color mutedColor: RmDialogTheme.mutedColor
    readonly property color borderColor: RmDialogTheme.borderColor

    function badgeInfo(type, methodId) {
        return RmStepTypeHelper.badgeInfo(type, methodId)
    }

    Rectangle {
        visible: root.selected
        width: 2
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        color: Theme.inesaPrimaryBlue
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: root.selected ? 14 : 16
        anchors.rightMargin: 16
        spacing: 10

        Item {
            Layout.preferredWidth: 10
            Layout.preferredHeight: 10
            Rectangle {
                anchors.centerIn: parent
                width: root.isCurrent ? 10 : 10
                height: root.isCurrent ? 10 : 10
                radius: 5
                visible: root.isCurrent
                color: Theme.inesaPrimaryBlue
                SequentialAnimation on opacity {
                    running: root.isCurrent
                    loops: Animation.Infinite
                    NumberAnimation { to: 0.35; duration: 700 }
                    NumberAnimation { to: 1.0; duration: 700 }
                }
            }
            Rectangle {
                anchors.centerIn: parent
                width: 10
                height: 10
                radius: 5
                visible: root.isDone && !root.isCurrent
                color: "#9900B42A"
            }
            Rectangle {
                anchors.centerIn: parent
                width: 10
                height: 10
                radius: 5
                visible: !root.isDone && !root.isCurrent
                color: "transparent"
                border.width: 2
                border.color: root.borderColor
            }
        }

        Label {
            text: "Ns" + String(root.step.ns || 0)
            font.pixelSize: 10
            font.family: "Consolas, monospace"
            color: root.mutedColor
        }

        SVG {
            width: 14
            height: 14
            iconName: root.badgeInfo(root.step.type, root.step.methodId).icon
            iconColor: root.badgeInfo(root.step.type, root.step.methodId).color
        }

        Label {
            Layout.fillWidth: true
            text: String(root.step.name || "")
            font.pixelSize: 12
            font.weight: root.isCurrent ? Font.Medium : Font.Normal
            color: root.isDone && !root.isCurrent ? root.mutedColor : root.fgColor
            elide: Text.ElideRight
        }
    }

    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: root.borderColor }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    signal clicked()
}
