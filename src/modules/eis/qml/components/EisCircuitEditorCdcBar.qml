pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

/**
 * DearEIS diagram footer: CDC input + Basic/Extended + status + copy.
 */
Rectangle {
    id: root

    required property var editor
    required property var style

    property alias cdcText: cdcIn.text

    color: style.panelBg
    border.color: style.border
    border.width: 1

    implicitHeight: content.implicitHeight + 20

    ColumnLayout {
        id: content
        anchors.fill: parent
        anchors.margins: 10
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Label {
                text: qsTr("CDC 输入")
                color: style.textDim
                font.pixelSize: style.fontBody
            }
            TextField {
                id: cdcIn
                Layout.fillWidth: true
                selectByMouse: true
                placeholderText: qsTr("e.g. R(RQ)(RQ)")
                color: style.text
                placeholderTextColor: style.textMuted
                background: Rectangle {
                    color: style.canvasBg
                    border.color: style.border
                    radius: style.radius
                }
            }
            Button {
                text: qsTr("Parse")
                implicitHeight: style.buttonHeight
                onClicked: root.editor.parseCdcInput(cdcIn.text)
            }
            Button {
                text: qsTr("Clear")
                implicitHeight: 28
                onClicked: {
                    cdcIn.text = ""
                    root.editor.clear()
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Label {
                text: qsTr("Basic CDC")
                color: style.textDim
                font.pixelSize: style.fontSmall
            }
            TextField {
                id: basicOut
                Layout.fillWidth: true
                readOnly: true
                selectByMouse: true
                text: root.editor.basicCdc
                color: root.editor.circuitValid ? style.text : style.error
                font.family: "Consolas, monospace"
                background: Rectangle {
                    color: style.canvasBg
                    border.color: style.border
                    radius: style.radius
                }
            }
            Button {
                text: qsTr("复制到剪贴板")
                implicitHeight: 28
                enabled: basicOut.text.length > 0
                onClicked: {
                    basicOut.selectAll()
                    basicOut.copy()
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Label {
                text: qsTr("Extended CDC")
                color: style.textDim
                font.pixelSize: style.fontSmall
            }
            TextField {
                id: extOut
                Layout.fillWidth: true
                readOnly: true
                selectByMouse: true
                text: root.editor.parametersReady ? root.editor.extendedCdc : root.editor.basicCdc
                color: root.editor.circuitValid ? style.text : style.error
                font.family: "Consolas, monospace"
                background: Rectangle {
                    color: style.canvasBg
                    border.color: style.border
                    radius: style.radius
                }
            }
            Button {
                text: qsTr("复制到剪贴板")
                implicitHeight: 28
                enabled: extOut.text.length > 0
                onClicked: {
                    extOut.selectAll()
                    extOut.copy()
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Label {
                text: qsTr("Status")
                color: style.textDim
                font.pixelSize: style.fontSmall
            }
            TextField {
                Layout.fillWidth: true
                readOnly: true
                text: root.editor.statusMessage
                color: root.editor.circuitValid ? style.ok : style.error
                font.pixelSize: style.fontSmall
                background: Rectangle {
                    color: style.canvasBg
                    border.color: style.border
                    radius: style.radius
                }
            }
        }
    }
}
