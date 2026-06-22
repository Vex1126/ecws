import QtQuick 2.15
import QtQuick.Controls 2.15

// 日期时间字符串输入（业务侧再校验格式）；常见于序列、审计时间戳
Column {
    id: root
    width: 260
    spacing: 4

    property string label: "开始时间"
    property alias text: field.text
    property string placeholder: "YYYY-MM-DD HH:mm:ss"
    property string errorText: ""
    property color errorColor: "#DC3545"
    property color labelTextColor: "#9aa3b5"
    property color textColor: "#ffffff"
    property color fieldBackground: "#3a3a3a"
    property color fieldBorderColor: "#3a3a3a"
    property color _fieldBorder: (root.errorText && root.errorText.length > 0) ? root.errorColor : root.fieldBorderColor

    Text {
        text: root.label
        color: root.labelTextColor
        font.pixelSize: 12
    }

    TextField {
        id: field
        width: parent.width
        topPadding: 8
        bottomPadding: 8
        color: root.textColor
        placeholderText: root.placeholder
        font.family: "Consolas, Courier New, monospace"
        background: Rectangle {
            color: root.fieldBackground
            border.width: 1
            border.color: root._fieldBorder
            radius: 4
        }
    }

    FormErrorLine {
        width: parent.width
        text: root.errorText
        errorColor: root.errorColor
    }
}
