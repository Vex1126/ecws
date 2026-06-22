import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

// 流路简图：阀/泵/柱/质谱 块 + 色 + 悬停说明
Item {
    id: root
    width: 520
    height: 72
    // 0=关/灰 1=通/绿 2=警告
    property var nodeStates: [1, 1, 1, 1]
    property color textColor: "#ffffff"
    property color borderColor: "#3a3a3a"
    property color goodColor: "#28A745"
    property color offColor: "#3a3a3a"
    property color warnColor: "#FFC107"

    function n(i) { return (nodeStates && i < nodeStates.length) ? nodeStates[i] : 0 }
    function col(s) { return s === 1 ? goodColor : s === 2 ? warnColor : offColor }

    RowLayout {
        anchors.fill: parent
        spacing: 8
        Repeater {
            model: [
                { t: "进样", tip: "六通阀" },
                { t: "泵", tip: "梯度泵" },
                { t: "柱", tip: "分析柱" },
                { t: "MS", tip: "质谱" }
            ]
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: col(root.n(index))
                border.color: root.borderColor
                radius: 4
                Text {
                    anchors.centerIn: parent
                    text: modelData.t
                    color: root.textColor
                    font.pixelSize: 12
                }
                ToolTip.text: modelData.tip
                ToolTip.visible: ma.containsMouse
                ToolTip.delay: 200
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true }
            }
        }
    }
}
