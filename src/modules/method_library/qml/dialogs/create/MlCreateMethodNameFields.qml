import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Ms.MethodLibrary 1.0

ColumnLayout {
    id: root

    property var host
    property alias newMethodName: nameField.text
    property alias newMethodNameEn: nameEnField.text

    Layout.fillWidth: true
    spacing: 12

    Label {
        text: qsTr("1. 设置方法名称")
        font.pixelSize: 16
        font.weight: Font.Medium
        color: MlDialogTheme.fgColor
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 8

        Label {
            text: qsTr("方法名称（中文）")
            font.pixelSize: 14
            color: MlDialogTheme.fgColor
        }

        TextField {
            id: nameField
            Layout.fillWidth: true
            placeholderText: qsTr("例如：优化的循环伏安法")
            text: host ? host.newMethodName : ""
            font.pixelSize: 14
            padding: 10
            background: Rectangle {
                radius: MlDialogTheme.dialogRadius
                color: MlDialogTheme.dialogBg
                border.width: 1
                border.color: nameField.activeFocus ? "#80206DB1" : MlDialogTheme.borderColor
            }
            onTextChanged: if (host) host.newMethodName = text
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 8

        Label {
            text: qsTr("方法名称（英文，可选）")
            font.pixelSize: 14
            color: MlDialogTheme.fgColor
        }

        TextField {
            id: nameEnField
            Layout.fillWidth: true
            placeholderText: qsTr("例如：Optimized CV")
            text: host ? host.newMethodNameEn : ""
            font.pixelSize: 14
            padding: 10
            background: Rectangle {
                radius: MlDialogTheme.dialogRadius
                color: MlDialogTheme.dialogBg
                border.width: 1
                border.color: nameEnField.activeFocus ? "#80206DB1" : MlDialogTheme.borderColor
            }
            onTextChanged: if (host) host.newMethodNameEn = text
        }
    }
}
