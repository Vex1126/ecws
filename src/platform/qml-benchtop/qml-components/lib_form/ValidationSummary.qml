import QtQuick 2.15
import QtQuick.Layouts 1.15

// 表单级校验摘要：messages 为字符串数组，空则整区可隐藏
Column {
    id: root
    width: 360
    spacing: 6
    visible: root.messages && root.messages.length > 0
    // Column.implicitHeight is read-only in Qt 6; drive layout size explicitly
    height: visible ? childrenRect.height : 0

    property var messages: []
    property string title: "请修正以下问题"
    property color surfaceColor: "#2a2a2a"
    property color borderColor: "#3a3a3a"
    property color textColor: "#ffffff"
    property color errorColor: "#DC3545"
    property color titleColor: "#ffffff"

    Rectangle {
        id: box
        width: parent.width
        color: root.surfaceColor
        border.color: root.borderColor
        border.width: 1
        radius: 6
        implicitHeight: innerCol.implicitHeight + 20
        height: implicitHeight
        ColumnLayout {
            id: innerCol
            anchors.fill: parent
            anchors.margins: 10
            spacing: 6
            Text {
                visible: root.title.length > 0
                text: root.title
                color: root.titleColor
                font.pixelSize: 12
                font.weight: Font.Medium
                Layout.fillWidth: true
            }
            Repeater {
                model: root.messages || []
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Text {
                        text: "•"
                        color: root.errorColor
                        font.pixelSize: 12
                    }
                    Text {
                        text: typeof modelData === "string" ? modelData : String(modelData)
                        color: root.textColor
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                }
            }
        }
    }
}
