import QtQuick
import QtQuick.Controls
import qtbase
import ec.MethodLibrary 1.0

Rectangle {
    id: root

    property string text: ""
    property bool selected: false

    signal triggered()

    radius: 8
    color: selected ? Theme.inesaPrimaryBlue : "#FFFFFF"
    border.width: 1
    border.color: selected ? Theme.inesaPrimaryBlue
                           : (chipMouse.containsMouse ? "#80206DB1" : "#E8E8E8")
    implicitWidth: chipLabel.implicitWidth + 24
    implicitHeight: 32

    Label {
        id: chipLabel
        anchors.centerIn: parent
        text: root.text
        font.pixelSize: 13
        color: selected ? "#FFFFFF" : "#1D2129"
    }

    MouseArea {
        id: chipMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.triggered()
    }
}
