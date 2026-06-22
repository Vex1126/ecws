import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../lib_input"

// 轻量统一样式消息框：OK / OK+Cancel / Yes+No+Cancel
Popup {
    id: box
    width: 360
    // 明确内容宽度，避免 contentItem.width: parent.width 与 height 互相绑定导致栈溢出
    height: col.implicitHeight + 2 * padding
    padding: 20
    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    property string title: "提示"
    property string message: ""
    property int standardButtons: 1
    // 1=仅确定  2=确定+取消  3=是+否+取消
    property color surfaceColor: "#2a2a2a"
    property color textColor: "#ffffff"
    property color secondaryTextColor: "#9aa3b5"
    property color borderColor: "#3a3a3a"
    property color primaryColor: "#206DB1"
    property color dangerColor: "#DC3545"

    signal accepted()
    signal rejected()
    signal yesClicked()
    signal noClicked()
    signal cancelClicked()

    // 勿在此定义 open()/close()：会与 Popup 同名方法遮蔽，box.open() → 无限递归栈溢出。

    background: Rectangle { color: box.surfaceColor; border.color: box.borderColor; border.width: 1; radius: 8 }

    contentItem: ColumnLayout {
        id: col
        width: box.width - 2 * box.padding
        spacing: 12

        Text {
            text: box.title
            color: box.textColor
            font.pixelSize: 16
            font.weight: Font.Medium
        }

        Text {
            text: box.message
            color: box.secondaryTextColor
            font.pixelSize: 13
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Item { Layout.preferredHeight: 8; Layout.preferredWidth: 0; visible: false }

        RowLayout {
            Layout.alignment: Qt.AlignRight
            spacing: 8

            FigmaButton {
                id: bYes
                text: "是"
                visible: box.standardButtons === 3
                onClicked: { box.yesClicked(); box.close() }
            }
            FigmaButton {
                id: bNo
                text: "否"
                visible: box.standardButtons === 3
                onClicked: { box.noClicked(); box.close() }
            }
            FigmaButton {
                id: bOk
                text: "确定"
                visible: box.standardButtons === 1 || box.standardButtons === 2
                onClicked: { box.accepted(); box.close() }
            }
            FigmaButton {
                id: bCancel2
                text: "取消"
                visible: box.standardButtons === 2
                onClicked: { box.cancelClicked(); box.rejected(); box.close() }
            }
            FigmaButton {
                id: bCancel3
                text: "取消"
                visible: box.standardButtons === 3
                onClicked: { box.cancelClicked(); box.rejected(); box.close() }
            }
        }
    }
}
