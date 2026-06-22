import QtQuick 2.15
import QtQuick.Controls 2.15

// Figma: TextArea
TextArea {
    id: root
    placeholderText: qsTr("TextArea")
    font.pixelSize: 14
    wrapMode: TextArea.Wrap
    implicitWidth: 240
    implicitHeight: 80
}
