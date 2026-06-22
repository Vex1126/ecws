import QtQuick 2.15
import QtQuick.Controls 2.15

// 顶栏式严重报警条（与 InfoBar 区分：强调级 + 必处理动作位）
Item {
    id: root
    width: 600
    height: 40
    property bool active: true
    property string level: "error"
    property string message: "质谱侧板温度异常，已降低功率"
    property color textColor: "#1a1a1a"
    property color errBg: "#ffcccc"
    property color warnBg: "#fff0cc"
    property color infoBg: "#cce5ff"
    signal dismissed()

    function bg() {
        if (level === "error") return errBg
        if (level === "warn") return warnBg
        return infoBg
    }

    visible: active
    Rectangle {
        anchors.fill: parent
        color: root.bg()
        border.width: 1
        border.color: "#ff6666"
        Row {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 8
            Text { text: level === "error" ? "▲" : "▷"; color: root.textColor; font.pixelSize: 14 }
            Text { text: root.message; color: root.textColor; font.pixelSize: 12; width: parent.width - 80; wrapMode: Text.WordWrap }
            Item { width: 1; height: 1; }
            Button { text: "关闭"; onClicked: { root.active = false; root.dismissed() } }
        }
    }
}
