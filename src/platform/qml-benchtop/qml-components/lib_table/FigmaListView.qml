import QtQuick 2.15
import QtQuick.Controls 2.15

// Figma: ListView
ListView {
    id: root
    width: 200
    height: 120
    clip: true
    model: 5
    delegate: Text {
        width: ListView.view.width
        height: 24
        leftPadding: 8
        verticalAlignment: Text.AlignVCenter
        text: qsTr("行 %1").arg(index)
        color: "#ffffff"
        font.pixelSize: 13
    }
}
