import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.MethodLibrary 1.0

Column {
    id: advancedPanel

    property var host
    property string remarkText: ""

    width: parent ? parent.width : implicitWidth
    spacing: 0

    Rectangle {
        width: parent.width
        radius: MlDialogTheme.dialogRadius
        color: MlDialogTheme.dialogBg
        border.width: 1
        border.color: MlDialogTheme.borderColor
        implicitHeight: advBody.implicitHeight + 48

        ColumnLayout {
            id: advBody
            anchors.fill: parent
            anchors.margins: 24
            spacing: 16

            Row {
                spacing: 8
                SVG {
                    width: 20
                    height: 20
                    iconName: "slidersH"
                    iconColor: MlDialogTheme.primaryColor
                    strokeWidth: MlDialogTheme.iconStrokeWidth
                }
                Label {
                    text: qsTr("高级设置")
                    font.pixelSize: 16
                    font.weight: Font.Medium
                    color: MlDialogTheme.fgColor
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8

                Label {
                    text: qsTr("备注信息")
                    font.pixelSize: 14
                    color: MlDialogTheme.fgColor
                }

                TextArea {
                    id: remarkField
                    Layout.fillWidth: true
                    Layout.preferredHeight: 96
                    readOnly: host ? host.readOnly : false
                    text: advancedPanel.remarkText
                    placeholderText: qsTr("输入实验备注...")
                    font.pixelSize: 14
                    wrapMode: TextArea.Wrap
                    padding: 12
                    color: host && host.readOnly ? MlDialogTheme.mutedColor : MlDialogTheme.fgColor
                    placeholderTextColor: MlDialogTheme.mutedColor
                    background: Rectangle {
                        radius: 4
                        border.width: 1
                        border.color: remarkField.activeFocus ? MlDialogTheme.primaryColor : MlDialogTheme.borderColor
                        color: host && host.readOnly ? MlDialogTheme.readOnlyFieldBg : MlDialogTheme.dialogBg
                    }
                    onTextChanged: {
                        if (host && host.readOnly)
                            return
                        advancedPanel.remarkText = text
                    }
                }
            }
        }
    }
}
