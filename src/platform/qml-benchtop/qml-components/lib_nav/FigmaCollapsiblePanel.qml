import QtQuick 2.15
import QtQuick.Controls 2.15
import "../lib_input"

// Figma: CollapsiblePanel（映射至 Expander）
Expander {
    id: root
    width: 300
    title: qsTr("可折叠区")
    Text { text: qsTr("子内容区"); color: "#cccccc"; }
}
