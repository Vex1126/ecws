import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

// 无数据 / 无连接 / 空列占位
ColumnLayout {
    id: root
    width: 320
    implicitHeight: col.implicitHeight

    property string iconGlyph: "◇"
    property string title: "暂无数据"
    property string message: "请调整筛选条件或稍后再试"
    property string actionLabel: ""
    property color textColor: "#ffffff"
    property color secondaryTextColor: "#9aa3b5"
    property color surfaceColor: "#2a2a2a"

    signal actionTriggered()

    ColumnLayout {
        id: col
        Layout.alignment: Qt.AlignHCenter
        width: parent.width
        spacing: 8

        Text {
            text: root.iconGlyph
            font.pixelSize: 36
            color: root.secondaryTextColor
            horizontalAlignment: Text.AlignHCenter
            Layout.alignment: Qt.AlignHCenter
        }

        Text {
            text: root.title
            color: root.textColor
            font.pixelSize: 16
            font.weight: Font.Medium
            horizontalAlignment: Text.AlignHCenter
            Layout.alignment: Qt.AlignHCenter
            width: parent.width
            wrapMode: Text.WordWrap
        }

        Text {
            text: root.message
            color: root.secondaryTextColor
            font.pixelSize: 13
            horizontalAlignment: Text.AlignHCenter
            width: parent.width
            wrapMode: Text.WordWrap
        }

        Button {
            visible: root.actionLabel.length > 0
            text: root.actionLabel
            Layout.alignment: Qt.AlignHCenter
            onClicked: root.actionTriggered()
        }
    }
}
