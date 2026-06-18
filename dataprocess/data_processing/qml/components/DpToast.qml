import QtQuick
import QtQuick.Controls

Rectangle {
    property alias text: toastLabel.text

    visible: text.length > 0
    width: toastLabel.implicitWidth + 28
    height: 32
    radius: 8
    color: "#202938"
    z: 10

    Label {
        id: toastLabel
        anchors.centerIn: parent
        color: "white"
        font.pixelSize: 12
    }
}
