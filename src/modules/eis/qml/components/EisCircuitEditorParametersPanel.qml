pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.EIS 1.0
import "." as EisComp

/**
 * DearEIS ParameterAdjustment sidebar (values, fixed, limits).
 */
Item {
    id: root

    property bool darkTheme: false
    property real uiScale: Math.min(1.5, Math.max(1.0, Screen.devicePixelRatio))

    EisComp.EisCircuitEditorStyle {
        id: deStyle
        darkTheme: root.darkTheme
    }
    readonly property var de: deStyle

    readonly property var editor: EisService.circuitEditor

    property int foldEpoch: 0
    property bool foldAllExpanded: true

    function foldAll() {
        foldAllExpanded = false
        foldEpoch++
    }

    function unfoldAll() {
        foldAllExpanded = true
        foldEpoch++
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            EisComp.EisCircuitEditorButton {
                Layout.fillWidth: true
                style: root.de
                compact: true
                text: qsTr("全部折叠")
                onClicked: root.foldAll()
            }
            EisComp.EisCircuitEditorButton {
                Layout.fillWidth: true
                style: root.de
                compact: true
                text: qsTr("全部展开")
                onClicked: root.unfoldAll()
            }
        }

        Label {
            Layout.fillWidth: true
            visible: root.editor.usingCppImpedance
            text: qsTr("使用内置 C++ 元件阻抗（R/C/L/Q/W/Tlm、Container 子电路等）。")
            wrapMode: Text.WordWrap
            font.pixelSize: root.de.fontSmall
            color: root.de.ok
        }
        Label {
            Layout.fillWidth: true
            visible: root.editor.circuitValid && !root.editor.parametersReady
                     && root.editor.pyimpspecError.length > 0
            text: root.editor.pyimpspecError
            wrapMode: Text.WordWrap
            font.pixelSize: root.de.fontSmall
            color: root.de.error
        }

        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

            Column {
                width: parent.width
                spacing: 8

                Repeater {
                    model: root.editor.parameters

                    delegate: Rectangle {
                        id: paramCard
                        required property var modelData
                        required property int index

                        width: parent.width
                        radius: root.de.radius
                        color: root.de.canvasBg
                        border.color: root.de.border
                        border.width: 1
                        implicitHeight: paramCol.implicitHeight + 16

                        property bool sectionOpen: true

                        Connections {
                            target: root
                            function onFoldEpochChanged() {
                                paramCard.sectionOpen = root.foldAllExpanded
                            }
                        }

                        ColumnLayout {
                            id: paramCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 8
                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                Label {
                                    Layout.fillWidth: true
                                    text: modelData.label || ""
                                    font.pixelSize: root.de.fontSubtitle
                                    font.weight: Font.Medium
                                    color: root.de.text
                                    elide: Text.ElideRight
                                }
                                ToolButton {
                                    text: paramCard.sectionOpen ? "▼" : "▶"
                                    onClicked: paramCard.sectionOpen = !paramCard.sectionOpen
                                }
                            }

                            Label {
                                Layout.fillWidth: true
                                visible: paramCard.sectionOpen && (modelData.description || "").length > 0
                                text: modelData.description || ""
                                wrapMode: Text.WordWrap
                                font.pixelSize: root.de.fontTiny
                                color: root.de.textDim
                            }

                            GridLayout {
                                visible: paramCard.sectionOpen
                                columns: 2
                                columnSpacing: 8
                                rowSpacing: 6
                                Layout.fillWidth: true

                                Label { text: qsTr("数值"); font.pixelSize: root.de.fontSmall; color: root.de.textDim }
                                TextField {
                                    Layout.fillWidth: true
                                    font.pixelSize: root.de.fontSmall
                                    text: String(modelData.value !== undefined ? modelData.value : "")
                                    inputMethodHints: Qt.ImhFormattedNumbersOnly
                                    onEditingFinished: {
                                        var v = parseFloat(text)
                                        if (!isNaN(v))
                                            root.editor.setParameterValue(index, v)
                                    }
                                }

                                Label { text: qsTr("固定"); font.pixelSize: root.de.fontSmall; color: root.de.textDim }
                                CheckBox {
                                    checked: !!modelData.fixed
                                    onToggled: root.editor.setParameterFixed(index, checked)
                                }

                                Label { text: qsTr("下限"); font.pixelSize: root.de.fontSmall; color: root.de.textDim }
                                RowLayout {
                                    Layout.fillWidth: true
                                    CheckBox {
                                        checked: !!modelData.lower_enabled
                                        onToggled: {
                                            var lim = parseFloat(lowerField.text)
                                            if (isNaN(lim)) lim = 0
                                            root.editor.setParameterLowerLimit(index, lim, checked)
                                        }
                                    }
                                    TextField {
                                        id: lowerField
                                        Layout.fillWidth: true
                                        font.pixelSize: root.de.fontSmall
                                        enabled: !!modelData.lower_enabled
                                        text: String(modelData.lower_limit !== undefined ? modelData.lower_limit : "")
                                        onEditingFinished: {
                                            if (!modelData.lower_enabled) return
                                            var v = parseFloat(text)
                                            if (!isNaN(v))
                                                root.editor.setParameterLowerLimit(index, v, true)
                                        }
                                    }
                                }

                                Label { text: qsTr("上限"); font.pixelSize: root.de.fontSmall; color: root.de.textDim }
                                RowLayout {
                                    Layout.fillWidth: true
                                    CheckBox {
                                        checked: !!modelData.upper_enabled
                                        onToggled: {
                                            var lim = parseFloat(upperField.text)
                                            if (isNaN(lim)) lim = 0
                                            root.editor.setParameterUpperLimit(index, lim, checked)
                                        }
                                    }
                                    TextField {
                                        id: upperField
                                        Layout.fillWidth: true
                                        font.pixelSize: root.de.fontSmall
                                        enabled: !!modelData.upper_enabled
                                        text: String(modelData.upper_limit !== undefined ? modelData.upper_limit : "")
                                        onEditingFinished: {
                                            if (!modelData.upper_enabled) return
                                            var v = parseFloat(text)
                                            if (!isNaN(v))
                                                root.editor.setParameterUpperLimit(index, v, true)
                                        }
                                    }
                                }
                            }

                            EisComp.EisCircuitEditorButton {
                                visible: paramCard.sectionOpen
                                Layout.fillWidth: true
                                style: root.de
                                compact: true
                                text: qsTr("重置")
                                onClicked: root.editor.resetParameter(index)
                            }
                        }
                    }
                }
            }
        }
    }
}
