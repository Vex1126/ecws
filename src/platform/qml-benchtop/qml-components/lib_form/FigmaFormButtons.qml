import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

// Figma: FormButtons
RowLayout {
    id: root
    spacing: 8
    implicitWidth: 280
    implicitHeight: 40

    Item { Layout.fillWidth: true; height: 1 }
    Button { text: qsTr("取消"); font.pixelSize: 13; flat: true }
    Button { text: qsTr("保存"); font.pixelSize: 13; highlighted: true }
}
