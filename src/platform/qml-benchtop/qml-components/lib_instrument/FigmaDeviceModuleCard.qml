import QtQuick 2.15
import QtQuick.Controls 2.15
import "../lib_input"

// Figma: DeviceModuleCard
Item {
    id: root
    width: 300
    height: 200

    Card {
        anchors.fill: parent
        title: qsTr("ESI 源 / 电喷雾")
        Column {
            width: parent.width
            spacing: 4
            Text { text: qsTr("模式: 正离子"); color: "#cccccc" }
            Text { text: qsTr("状态: 就绪"); color: "#28A745" }
        }
    }
}
