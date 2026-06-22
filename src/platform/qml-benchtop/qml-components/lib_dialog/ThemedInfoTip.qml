import QtQuick 2.15
import QtQuick.Controls 2.15

// 小型「?」+ ToolTip 的主题化浮层（Qt6 下 ToolTip.background 需写在子 ToolTip 上，非附加类型）
RoundButton {
    id: root
    width: 24
    height: 24
    padding: 0
    text: "?"
    flat: true
    hoverEnabled: true

    property string tip: ""
    property color surface: "#2a2a2a"
    property color textOnSurface: "#ffffff"
    property color tipFrameColor: "#3a3a3a"

    contentItem: Text {
        text: root.text
        color: root.textOnSurface
        font.pixelSize: 13
        horizontalAlignment: Text.AlignHCenter
    }

    ToolTip {
        text: root.tip
        delay: 200
        timeout: 8000
        visible: root.hovered && root.tip.length > 0
        background: Rectangle {
            color: root.surface
            border.color: root.tipFrameColor
            border.width: 1
            radius: 4
        }
    }
}
