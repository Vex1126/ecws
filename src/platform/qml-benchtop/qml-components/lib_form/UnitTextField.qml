import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

// 标签 + 输入 + 单位后缀
Column {
    id: root
    width: 240
    spacing: 4

    property string label: "流速"
    property alias text: textField.text
    property string unit: "mL/min"
    property string placeholder: ""
    property color labelTextColor: "#9aa3b5"
    property color textColor: "#ffffff"
    property color fieldBackground: "#3a3a3a"
    property color fieldBorderColor: "#3a3a3a"
    property color unitColor: "#9aa3b5"
    property bool readOnly: false
    property string errorText: ""
    property color errorColor: "#DC3545"
    // 有错误时描边用 errorColor，与 ThemeManager.applyTheme(errorColor) 搭配
    property color _fieldBorder: (root.errorText && root.errorText.length > 0) ? root.errorColor : root.fieldBorderColor

    Text {
        text: root.label
        color: root.labelTextColor
        font.pixelSize: 12
    }

    RowLayout {
        width: parent.width
        spacing: 0

        TextField {
            id: textField
            Layout.fillWidth: true
            topPadding: 6
            bottomPadding: 6
            readOnly: root.readOnly
            color: root.textColor
            placeholderText: root.placeholder
            background: Rectangle {
                color: root.fieldBackground
                border.width: 1
                border.color: root._fieldBorder
                radius: 4
            }
        }

        Rectangle {
            color: root.fieldBackground
            border.width: 1
            border.color: root._fieldBorder
            width: unitPad.width + 12
            height: textField.height
            Text {
                id: unitPad
                anchors.centerIn: parent
                text: root.unit
                color: root.unitColor
                font.pixelSize: 12
            }
        }
    }

    FormErrorLine {
        width: parent.width
        text: root.errorText
        errorColor: root.errorColor
    }
}
