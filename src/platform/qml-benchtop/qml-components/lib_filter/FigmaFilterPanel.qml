import QtQuick 2.15
import QtQuick.Controls 2.15

// Figma: FilterPanel
Column {
    id: root
    width: 300
    spacing: 8

    Text {
        text: qsTr("筛选条件")
        color: "#9aa3b5"
        font.pixelSize: 12
    }
    CheckBox { text: qsTr("仅看运行中"); font.pixelSize: 13; checked: true }
    CheckBox { text: qsTr("含子节点"); font.pixelSize: 13 }
    CheckBox { text: qsTr("高离子流"); font.pixelSize: 13 }
}
