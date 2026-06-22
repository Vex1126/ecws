import QtQuick 2.15
import QtQuick.Controls 2.15

// Figma: ComboBox
ComboBox {
    id: root
    model: [qsTr("Item A"), qsTr("Item B"), qsTr("Item C")]
    font.pixelSize: 14
    implicitWidth: 200
    implicitHeight: 36
}
