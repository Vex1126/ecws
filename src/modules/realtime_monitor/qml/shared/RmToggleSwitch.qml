import QtQuick
import qtbase
import ec.RealtimeMonitor 1.0

Item {
    id: root
    implicitWidth: 36
    implicitHeight: 20

    property bool checked: false
    signal toggled(bool checked)

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Theme.inesaPrimaryBlue : "#E5E6EB"

        Rectangle {
            width: 16
            height: 16
            radius: 8
            color: "#FFFFFF"
            y: 2
            x: root.checked ? parent.width - width - 2 : 2
            Behavior on x { NumberAnimation { duration: 120 } }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.checked = !root.checked
                root.toggled(root.checked)
            }
        }
    }
}
