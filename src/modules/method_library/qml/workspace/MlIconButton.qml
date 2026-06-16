import QtQuick
import qtbase
import Ms.MethodLibrary 1.0

Rectangle {
    id: btn

    property string iconName: "eye"
    property color iconColor: "#86909C"
    property string toolTip: ""
    property bool hoverDestructive: false

    signal triggered()

    width: 36
    height: 36
    radius: 8
    color: btnMouse.containsMouse
           ? (hoverDestructive ? "#1AF53F3F" : "#FFFFFF")
           : "transparent"
    border.width: btnMouse.containsMouse ? 1 : 0
    border.color: hoverDestructive ? "#4DF53F3F" : "#E8E8E8"

    SVG {
        anchors.centerIn: parent
        width: 16
        height: 16
        iconName: btn.iconName
        iconColor: btn.iconColor
        strokeWidth: 2
    }

    MouseArea {
        id: btnMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.triggered()
    }
}
