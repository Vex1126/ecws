import QtQuick 2.15

// 输入框下方单行/多行错误说明，与 UnitTextField、DateTimeField 的 errorText 搭配
Item {
    id: root
    width: 240
    height: visible ? errText.contentHeight : 0
    visible: root.text.length > 0

    property string text: ""
    property color errorColor: "#DC3545"

    Text {
        id: errText
        width: parent.width
        text: root.text
        color: root.errorColor
        font.pixelSize: 11
        wrapMode: Text.WordWrap
    }
}
