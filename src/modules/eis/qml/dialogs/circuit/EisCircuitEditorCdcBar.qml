import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.EIS 1.0

/**
 * DearEIS diagram footer: CDC input + Basic/Extended + status + copy.
 */
Rectangle {
    id: root

    required property var editor
    /** Chrome tokens (EisCircuitEditorStyle). Not named `style` — avoids QML Controls name clash. */
    required property var editorStyle
    /** Optional — explicit canvas refresh after Parse (Repeater cache). */
    property var canvas: null

    property alias cdcText: cdcIn.text

    /** Explicit sync — readOnly TextField bindings do not reliably track graphChanged. */
    function syncDisplayFromEditor(updateInput) {
        var ed = root.editor
        basicOut.text = ed.basicCdc
        extOut.text = ed.parametersReady ? ed.extendedCdc : ed.basicCdc
        statusOut.text = ed.statusMessage
        if (updateInput && !cdcIn.activeFocus)
            cdcIn.text = ed.basicCdc
    }

    function runParse() {
        var ed = EisService.circuitEditor
        var text = cdcIn.text.trim()
        cdcIn.focus = false
        if (text.length === 0) {
            ed.clear()
            syncDisplayFromEditor(true)
            if (root.canvas)
                root.canvas.forceGraphRefresh()
            return
        }
        ed.loadFromCdc(text)
        syncDisplayFromEditor(true)
        if (root.canvas)
            root.canvas.forceGraphRefresh()
    }

    color: editorStyle.panelBg
    border.color: editorStyle.border
    border.width: 1

    implicitHeight: content.implicitHeight + 20

    Connections {
        target: root.editor
        function onGraphChanged() {
            root.syncDisplayFromEditor(!cdcIn.activeFocus)
        }
        function onParametersChanged() {
            root.syncDisplayFromEditor(false)
        }
        function onParameterValuesChanged() {
            root.syncDisplayFromEditor(false)
        }
    }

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
                color: editorStyle.textDim
                font.pixelSize: editorStyle.fontBody
            }
            TextField {
                id: cdcIn
                Layout.fillWidth: true
                selectByMouse: true
                font.pixelSize: editorStyle.fontSmall
                placeholderText: qsTr("e.g. R(RQ)(RQ)")
                color: editorStyle.text
                placeholderTextColor: editorStyle.textMuted
                background: Rectangle {
                    color: editorStyle.canvasBg
                    border.color: editorStyle.border
                    radius: editorStyle.radius
                }
                Keys.onReturnPressed: root.runParse()
                Keys.onEnterPressed: root.runParse()
            }
            EisCircuitEditorButton {
                style: root.editorStyle
                compact: true
                text: qsTr("Parse")
                Layout.minimumWidth: implicitWidth
                Layout.preferredHeight: implicitHeight
                onClicked: root.runParse()
            }
            EisCircuitEditorButton {
                style: root.editorStyle
                compact: true
                text: qsTr("Clear")
                Layout.minimumWidth: implicitWidth
                Layout.preferredHeight: implicitHeight
                onClicked: {
                    cdcIn.text = ""
                    EisService.circuitEditor.clear()
                    root.syncDisplayFromEditor(true)
                    if (root.canvas)
                        root.canvas.forceGraphRefresh()
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Label {
                text: qsTr("Basic CDC")
                color: editorStyle.textDim
                font.pixelSize: editorStyle.fontSmall
            }
            TextField {
                id: basicOut
                Layout.fillWidth: true
                readOnly: true
                selectByMouse: true
                font.pixelSize: editorStyle.fontSmall
                color: root.editor.circuitValid ? editorStyle.text : editorStyle.error
                font.family: "Consolas, monospace"
                background: Rectangle {
                    color: editorStyle.canvasBg
                    border.color: editorStyle.border
                    radius: editorStyle.radius
                }
            }
            EisCircuitEditorButton {
                style: root.editorStyle
                compact: true
                text: qsTr("复制到剪贴板")
                enabled: basicOut.text.length > 0
                Layout.minimumWidth: implicitWidth
                Layout.preferredHeight: implicitHeight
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
                color: editorStyle.textDim
                font.pixelSize: editorStyle.fontSmall
            }
            TextField {
                id: extOut
                Layout.fillWidth: true
                readOnly: true
                selectByMouse: true
                font.pixelSize: editorStyle.fontSmall
                color: root.editor.circuitValid ? editorStyle.text : editorStyle.error
                font.family: "Consolas, monospace"
                background: Rectangle {
                    color: editorStyle.canvasBg
                    border.color: editorStyle.border
                    radius: editorStyle.radius
                }
            }
            EisCircuitEditorButton {
                style: root.editorStyle
                compact: true
                text: qsTr("复制到剪贴板")
                enabled: extOut.text.length > 0
                Layout.minimumWidth: implicitWidth
                Layout.preferredHeight: implicitHeight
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
                color: editorStyle.textDim
                font.pixelSize: editorStyle.fontSmall
            }
            TextField {
                id: statusOut
                Layout.fillWidth: true
                readOnly: true
                font.pixelSize: editorStyle.fontSmall
                color: root.editor.circuitValid ? editorStyle.ok : editorStyle.error
                background: Rectangle {
                    color: editorStyle.canvasBg
                    border.color: editorStyle.border
                    radius: editorStyle.radius
                }
            }
        }
    }
}
