import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Ms.ExperimentsSeq 1.0

Popup {
    id: root

    signal confirmed(string fileName)

    property string defaultName: ""

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 0
    width: parent ? Math.min(420, Math.round(parent.width * 0.9)) : 420
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - implicitHeight) / 2) : 0

    onOpened: fileField.text = String(root.defaultName || "")

    Overlay.modal: Rectangle { color: EsDialogTheme.overlayDimHeavy }

    background: Rectangle {
        radius: EsDialogTheme.dialogRadius
        color: EsDialogTheme.dialogBg
        border.width: 1
        border.color: EsDialogTheme.borderColor
    }

    contentItem: ColumnLayout {
        spacing: 0

        EsDialogHeader {
            title: qsTr("保存实验序列")
            onCloseClicked: root.close()
        }

        EsDialogSeparator {}

        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.topMargin: 20
            Layout.bottomMargin: 20
            spacing: 12

            Label {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: qsTr("将保存序列设置及全部步骤参数为 .lps 文件。")
                font.pixelSize: 13
                color: EsDialogTheme.mutedColor
            }

            Label {
                text: qsTr("文件名")
                font.pixelSize: 12
                color: EsDialogTheme.mutedColor
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 0

                TextField {
                    id: fileField
                    Layout.fillWidth: true
                    font.pixelSize: 13
                    placeholderText: qsTr("请输入文件名")
                    onAccepted: root.confirmSave()
                    background: Rectangle {
                        radius: 8
                        color: "#FFFFFF"
                        border.width: 1
                        border.color: EsDialogTheme.borderColor
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 56
                    Layout.preferredHeight: fileField.implicitHeight
                    color: EsDialogTheme.mutedBg
                    border.width: 1
                    border.color: EsDialogTheme.borderColor
                    Label {
                        anchors.centerIn: parent
                        text: ".lps"
                        font.pixelSize: 13
                        font.family: "Consolas, monospace"
                        color: EsDialogTheme.mutedColor
                    }
                }
            }
        }

        EsDialogSeparator {}

        EsDialogFooter {
            primaryText: qsTr("保存")
            primaryVisible: true
            onCancelClicked: root.close()
            onPrimaryClicked: root.confirmSave()
        }
    }

    function confirmSave() {
        const trimmed = fileField.text.trim()
        if (!trimmed)
            return
        root.confirmed(trimmed.replace(/\.lps$/i, ""))
        root.close()
    }
}
