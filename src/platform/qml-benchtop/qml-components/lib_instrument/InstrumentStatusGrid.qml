import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

// 多路仪表示意格（真值接业务数据）
Item {
    id: root
    width: 400
    height: 120
    property var labels: ["真空", "背压", "柱温", "源温"]
    property var values: ["2e-6", "120", "40.0", "210"]
    property var units: ["Torr", "bar", "°C", "°C"]
    property color backgroundColor: "#2a2a2a"
    property color textColor: "#ffffff"
    property color secondaryTextColor: "#9aa3b5"
    property color borderColor: "#3a3a3a"
    property color valueColor: "#206DB1"

    GridLayout {
        anchors.fill: parent
        columns: 2
        rowSpacing: 6
        columnSpacing: 12
        Repeater {
            model: root.labels.length
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 50
                color: root.backgroundColor
                border.color: root.borderColor
                radius: 4
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 6
                    Text { text: root.labels[index]; color: root.secondaryTextColor; font.pixelSize: 11 }
                    Item { Layout.fillWidth: true }
                    Text { text: root.values[index] + " " + root.units[index]; color: root.valueColor; font.pixelSize: 14; font.weight: Font.Medium }
                }
            }
        }
    }
}
