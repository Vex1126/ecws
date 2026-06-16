import QtQuick
import Ms.MethodLibrary 1.0

Rectangle {
    id: root

    property bool active: false

    signal triggered()

    width: 36
    height: 36
    radius: 8
    color: root.active
           ? (favMouse.containsMouse ? "#33FF7D00" : "#1AFF7D00")
           : (favMouse.containsMouse ? "#FFFFFF" : "transparent")
    border.width: root.active ? 1 : (favMouse.containsMouse ? 1 : 0)
    border.color: root.active ? "#4DFF7D00" : "#E8E8E8"

    MlStarIcon {
        anchors.centerIn: parent
        filled: root.active
        size: 16
        color: root.active ? "#FF7D00" : "#86909C"
    }

    MouseArea {
        id: favMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.triggered()
    }
}
