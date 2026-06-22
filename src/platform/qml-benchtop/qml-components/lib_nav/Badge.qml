import QtQuick 2.15
import QtQuick.Controls 2.15

// 角标 / 状态小圆角片
Rectangle {
    id: root
    implicitWidth: Math.max(20, content.implicitWidth + 10)
    implicitHeight: 20
    radius: 10
    color: {
        switch (root.variant) {
        case "primary": return root.primaryColor
        case "success": return root.successColor
        case "warning": return root.warningColor
        case "error": return root.errorColor
        default: return root.neutralColor
        }
    }

    property string text: "0"
    property string variant: "default" // default | primary | success | warning | error
    property color textOnBadge: "#1a1a1a"
    property color primaryColor: "#206DB1"
    property color successColor: "#28A745"
    property color warningColor: "#FFC107"
    property color errorColor: "#DC3545"
    property color neutralColor: "#3a3a3a"

    Text {
        id: content
        anchors.centerIn: parent
        text: root.text
        color: (root.variant === "default" || root.variant === "") ? root.textOnBadge : "#ffffff"
        font.pixelSize: 11
        font.weight: Font.Medium
    }
}
