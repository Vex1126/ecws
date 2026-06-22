import QtQuick 2.15
import "../lib_input"

// Figma: 分组框（与 lib_input/GroupBox 对齐；勿用 Qt.Controls 的 GroupBox，会覆盖自定义 GroupBox）
Item {
    id: root
    width: 300
    height: 200

    GroupBox {
        anchors.fill: parent
        title: qsTr("Figma · GroupBox")
        Text { text: qsTr("组内内容"); color: "#e0e0e0" }
    }
}
