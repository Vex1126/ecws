import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

// 仪器连接/会话条：状态码 + 说明，可与 RunControlBar 等并列顶栏
Item {
    id: root
    width: 600
    height: 36
    property string state: "disconnected"
    // disconnected | connected | reconnecting | readonly | simulation
    property string detail: ""
    property color surfaceColor: "#2a2a2a"
    property color borderColor: "#3a3a3a"
    property color textColor: "#ffffff"
    property color secondaryTextColor: "#9aa3b5"
    property color accentColor: "#206DB1"
    property color errorColor: "#DC3545"
    property color warnColor: "#FFC107"
    property color successColor: "#28A745"

    function _label() {
        switch (state) {
        case "connected":
            return "已连接"
        case "reconnecting":
            return "重连中"
        case "readonly":
            return "只读"
        case "simulation":
            return "仿真"
        default:
            return "未连接"
        }
    }

    function _dot() {
        switch (state) {
        case "connected":
            return successColor
        case "reconnecting":
            return warnColor
        case "readonly":
            return accentColor
        case "simulation":
            return secondaryTextColor
        default:
            return errorColor
        }
    }

    Rectangle {
        anchors.fill: parent
        color: root.surfaceColor
        border.width: 1
        border.color: root.borderColor
        radius: 4
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 8
            Rectangle {
                width: 8
                height: 8
                radius: 4
                color: root._dot()
            }
            Text {
                text: root._label()
                color: root.textColor
                font.pixelSize: 12
                font.weight: Font.Medium
            }
            Text {
                visible: root.detail.length > 0
                text: root.detail
                color: root.secondaryTextColor
                font.pixelSize: 11
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }
    }
}
