import QtQuick 2.15
import "../lib_input"

// Figma: 卡片容器（与 lib_input/Card 对齐的薄封装；需目录 import 否则 Card 在 lib_nav 下无法解析）
Item {
    id: root
    width: 300
    height: 200

    Card {
        anchors.fill: parent
        title: qsTr("Figma · Card")
        Text {
            text: qsTr("卡片内示例内容")
            color: "#e0e0e0"
            font.pixelSize: 13
        }
    }
}
