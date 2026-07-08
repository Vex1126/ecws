pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.EIS 1.0

/**
 * Nested graph editor for a Container node's inner CDC (DearEIS node_subcircuit).
 */
Popup {
    id: root

    parent: Overlay.overlay

    signal accepted()
    signal rejected()

    /** Set before open() from EisCircuitEditorDialog (not required — avoids create-time warning). */
    property int containerNodeId: 0

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 0

    readonly property var editor: EisService.circuitEditor

    EisCircuitEditorStyle {
        id: deStyle
        darkTheme: false
    }
    readonly property var de: deStyle
    readonly property real uiScale: deStyle.uiScale

    width: Math.min(Math.round(820 * uiScale), (parent ? parent.width : 820) - 32)
    height: Math.min(Math.round(520 * uiScale), (parent ? parent.height : 520) - 32)
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - height) / 2) : 0

    property bool _acceptedViaOk: false

    Overlay.modal: Rectangle { color: "#60000000" }

    background: Rectangle {
        radius: de.radiusMedium
        color: de.windowBg
        border.width: 1
        border.color: de.border
    }

    onOpened: {
        root._acceptedViaOk = false
        if (root.containerNodeId <= 0) {
            root.close()
            return
        }
        if (!root.editor.beginSubcircuitEdit(root.containerNodeId))
            root.close()
    }

    onClosed: {
        if (!root._acceptedViaOk) {
            root.editor.cancelSubcircuitEdit()
            root.rejected()
        }
        root._acceptedViaOk = false
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        Label {
            text: qsTr("Container 子电路（图形编辑）")
            font.pixelSize: de.fontSubtitle
            font.weight: Font.Medium
            color: de.text
        }

        Label {
            Layout.fillWidth: true
            text: qsTr("编辑完成后点「应用」写回主电路；取消则丢弃子电路更改。")
            wrapMode: Text.WordWrap
            font.pixelSize: de.fontSmall
            color: de.textDim
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 8

            Rectangle {
                Layout.preferredWidth: Math.round(160 * uiScale)
                Layout.fillHeight: true
                color: de.panelBg
                radius: de.radius
                border.color: de.border

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 4
                    Label {
                        text: qsTr("元件")
                        font.pixelSize: de.fontSmall
                        font.weight: Font.Medium
                        color: de.textDim
                    }
                    ScrollView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                        ScrollBar.vertical.policy: ScrollBar.AsNeeded
                        Column {
                            width: parent.width
                            spacing: 1
                            Repeater {
                                model: root.editor.elementPaletteEntries()
                                delegate: Rectangle {
                                    required property var modelData
                                    width: parent.width
                                    height: de.paletteRowHeight
                                    radius: 2
                                    color: paletteMouse.containsMouse
                                           ? (de.darkTheme ? "#3d4a5c" : "#E8F4FC")
                                           : "transparent"
                                    readonly property string elementSymbol: String(modelData.symbol || "")

                                    Label {
                                        anchors.fill: parent
                                        anchors.leftMargin: 6
                                        anchors.rightMargin: 4
                                        text: modelData.symbol || ""
                                        font.pixelSize: de.paletteFontSize
                                        color: paletteMouse.containsMouse ? de.text : de.textDim
                                        verticalAlignment: Text.AlignVCenter
                                        elide: Text.ElideRight
                                    }

                                    MouseArea {
                                        id: paletteMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: {
                                            var cx = subCanvas.contentWidth / 2 - subCanvas.nodeWidth / 2
                                            var cy = subCanvas.contentHeight / 2 - subCanvas.nodeHeight / 2
                                            if (modelData.is_container) {
                                                var inner = modelData.inner_cdc || "R"
                                                if (inner.length > 0 && inner[0] !== "[")
                                                    inner = "[" + inner + "]"
                                                root.editor.addContainer(inner, cx, cy)
                                            } else {
                                                root.editor.addElement(elementSymbol, cx, cy)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    EisCircuitEditorButton {
                        Layout.fillWidth: true
                        style: de
                        compact: true
                        text: qsTr("添加节点")
                        onClicked: root.editor.addDummy(
                                    subCanvas.contentWidth / 2 - subCanvas.nodeWidth / 2,
                                    subCanvas.contentHeight / 2 - subCanvas.nodeHeight / 2)
                    }
                }
            }

            EisCircuitEditorCanvas {
                id: subCanvas
                Layout.fillWidth: true
                Layout.fillHeight: true
                editorStyle: deStyle
                uiScale: root.uiScale
            }
        }

        GridLayout {
            columns: 2
            columnSpacing: 8
            Layout.fillWidth: true
            Label { text: qsTr("Basic CDC"); font.pixelSize: de.fontSmall; color: de.textDim }
            TextField {
                Layout.fillWidth: true
                readOnly: true
                font.pixelSize: de.fontSmall
                text: root.editor.basicCdc
                color: root.editor.circuitValid ? de.text : de.error
            }
            Label { text: qsTr("状态"); font.pixelSize: de.fontSmall; color: de.textDim }
            TextField {
                Layout.fillWidth: true
                readOnly: true
                font.pixelSize: de.fontSmall
                text: root.editor.statusMessage
                color: root.editor.circuitValid ? de.text : de.error
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Item { Layout.fillWidth: true }
            EisCircuitEditorButton {
                style: de
                text: qsTr("取消")
                onClicked: root.close()
            }
            EisCircuitEditorButton {
                style: de
                primary: true
                text: qsTr("应用")
                enabled: root.editor.circuitValid
                onClicked: {
                    if (!root.editor.applySubcircuitEdit())
                        return
                    root._acceptedViaOk = true
                    root.accepted()
                    root.close()
                }
            }
        }
    }
}
