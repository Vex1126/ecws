pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.EIS 1.0

/**
 * DearEIS ParameterAdjustment sidebar (values, fixed, limits).
 */
Item {
    id: root

    property bool darkTheme: false
    property real uiScale: Math.min(1.5, Math.max(1.0, Screen.devicePixelRatio))

    EisCircuitEditorStyle {
        id: deStyle
        darkTheme: root.darkTheme
    }
    readonly property var de: deStyle

    readonly property var editor: EisService.circuitEditor

    function sliderLower(parameter) {
        var value = Number(parameter.lower_limit)
        return isFinite(value) ? value : 0
    }

    function sliderUpper(parameter) {
        var value = Number(parameter.upper_limit)
        if (isFinite(value) && value > sliderLower(parameter))
            return value
        var current = Math.abs(Number(parameter.value))
        return Math.max(sliderLower(parameter) + 1, current > 0 ? current * 1000000 : 1)
    }

    function sliderUsesLog(parameter) {
        var lower = sliderLower(parameter)
        var upper = sliderUpper(parameter)
        var current = Math.abs(Number(parameter.value))
        if (upper <= lower)
            return false
        if (lower > 0)
            return upper / lower > 10000
        return upper > Math.max(1, current) * 10000
    }

    function sliderLogFloor(parameter) {
        var lower = sliderLower(parameter)
        if (lower > 0)
            return lower
        var current = Math.abs(Number(parameter.value))
        return Math.max(1e-300, current > 0 ? current * 1e-6 : 1e-12)
    }

    function parameterToSlider(parameter) {
        var lower = sliderLower(parameter)
        var upper = sliderUpper(parameter)
        var value = Math.max(lower, Math.min(upper, Number(parameter.value)))
        if (!sliderUsesLog(parameter))
            return upper > lower ? (value - lower) / (upper - lower) : 0
        if (value <= lower)
            return 0
        var floor = sliderLogFloor(parameter)
        value = Math.max(floor, value)
        return (Math.log(value) - Math.log(floor)) / (Math.log(upper) - Math.log(floor))
    }

    function sliderToParameter(parameter, position) {
        var lower = sliderLower(parameter)
        var upper = sliderUpper(parameter)
        var p = Math.max(0, Math.min(1, position))
        if (!sliderUsesLog(parameter))
            return lower + p * (upper - lower)
        if (p <= 0)
            return lower
        var floor = sliderLogFloor(parameter)
        return Math.exp(Math.log(floor) + p * (Math.log(upper) - Math.log(floor)))
    }

    // Use four significant digits for non-resistance parameters.
    function formatSignificant(value) {
        var number = Number(value)
        if (!isFinite(number))
            return String(value === undefined ? "" : value)
        if (number === 0)
            return "0"
        var exponent = Math.floor(Math.log(Math.abs(number)) / Math.LN10)
        if (exponent < -4 || exponent >= 4)
            return number.toExponential(3)
                         .replace(/\.0+e/, "e")
                         .replace(/(\.\d*?)0+e/, "$1e")
                         .replace(/e\+?(-?)0+(\d+)/, "e$1$2")
        // Strip only fractional trailing zeroes. The previous /\.?0+$/ also
        // changed integer 1000 into 1 when the parameter unit was not treated
        // as a resistance.
        return number.toPrecision(4)
                     .replace(/(\.\d*?)0+$/, "$1")
                     .replace(/\.$/, "")
    }

    function formatInteger(value) {
        var number = Number(value)
        if (!isFinite(number))
            return String(value === undefined ? "" : value)
        return String(Math.round(number))
    }

    function isResistanceParameter(parameter) {
        var unit = String(parameter && parameter.unit !== undefined ? parameter.unit : "")
                       .toLowerCase()
        return unit.indexOf("Ω") >= 0 || unit.indexOf("ohm") >= 0
    }

    function normalizeParameterValue(parameter, value) {
        var number = Number(value)
        return isResistanceParameter(parameter) ? Math.round(number) : number
    }

    function formatParameterValue(parameter, value) {
        return isResistanceParameter(parameter) ? formatInteger(value) : formatSignificant(value)
    }

    function parameterRowById(paramId) {
        if (!paramId || !root.editor)
            return null
        var row = root.editor.getParameterById(String(paramId))
        return row && row.id !== undefined ? row : null
    }

    function parseParameterInput(rawText) {
        var normalized = String(rawText).trim().replace(",", ".")
        if (normalized.length === 0)
            return NaN
        return parseFloat(normalized)
    }

    function commitParameterValueById(paramId, field, rawText) {
        if (!paramId || !root.editor)
            return false
        var row = root.parameterRowById(paramId)
        if (!row)
            return false
        var v = root.normalizeParameterValue(row, root.parseParameterInput(rawText))
        if (!isFinite(v))
            return false
        if (!root.editor.setParameterValueById(String(paramId), v))
            return false
        var saved = root.parameterRowById(paramId)
        field.text = root.formatParameterValue(saved || row,
                                               saved && saved.value !== undefined
                                               ? saved.value : v)
        return true
    }

    function refreshValueField(field, paramId) {
        if (!field || field.activeFocus || !paramId)
            return
        var row = root.parameterRowById(paramId)
        if (!row || row.value === undefined)
            return
        field.text = root.formatParameterValue(row, row.value)
    }

    function refreshLimitField(field, paramId, limitKey, enabledKey) {
        if (!field || field.activeFocus || !paramId)
            return
        var row = root.parameterRowById(paramId)
        if (!row)
            return
        if (enabledKey && !row[enabledKey]) {
            field.text = limitKey === "lower_limit" ? "-∞" : "∞"
            return
        }
        field.text = root.formatParameterValue(row, row[limitKey])
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        Label {
            Layout.fillWidth: true
            visible: root.editor.circuitValid && root.editor.parametersReady
                     && (root.editor.parameters || []).length === 0
            text: qsTr("当前电路没有可调参数。")
            wrapMode: Text.WordWrap
            font.pixelSize: root.de.fontSmall
            color: root.de.textDim
        }

        Label {
            Layout.fillWidth: true
            visible: root.editor.circuitValid && !root.editor.parametersReady
            text: qsTr("正在加载参数…")
            font.pixelSize: root.de.fontSmall
            color: root.de.textDim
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
                        readonly property string parameterId: modelData && modelData.id
                                                  ? String(modelData.id) : ""

                        width: parent.width
                        radius: root.de.radius
                        color: root.de.canvasBg
                        border.color: root.de.border
                        border.width: 1
                        height: paramCol.implicitHeight + 16

                        ColumnLayout {
                            id: paramCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 8
                            spacing: 6

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 34
                                radius: 3
                                color: root.de.panelBg

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 4
                                    spacing: 6

                                    Label {
                                        Layout.fillWidth: true
                                        text: modelData.label || ""
                                        font.pixelSize: root.de.fontSubtitle
                                        font.weight: Font.Medium
                                        color: root.de.text
                                        elide: Text.ElideRight
                                    }
                                }
                            }

                            GridLayout {
                                columns: 3
                                columnSpacing: 8
                                rowSpacing: 6
                                Layout.fillWidth: true

                                Label { text: qsTr("数值"); font.pixelSize: root.de.fontSmall; color: root.de.textDim }
                                TextField {
                                    id: valueField
                                    Layout.fillWidth: true
                                    font.pixelSize: root.de.fontSmall
                                    inputMethodHints: root.isResistanceParameter(modelData)
                                                      ? Qt.ImhDigitsOnly
                                                      : Qt.ImhFormattedNumbersOnly
                                    selectByMouse: true
                                    Component.onCompleted: root.refreshValueField(valueField,
                                                                                  paramCard.parameterId)
                                    onEditingFinished: root.commitParameterValueById(
                                                           paramCard.parameterId,
                                                           valueField, text)
                                }
                                CheckBox {
                                    checked: !!modelData.fixed
                                    text: "F"
                                    onToggled: root.editor.setParameterFixed(index, checked)
                                    ToolTip.visible: hovered
                                    ToolTip.text: qsTr("拟合时固定此参数")
                                }

                                Item { Layout.preferredWidth: 1; Layout.preferredHeight: 1 }
                                Slider {
                                    id: valueSlider
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 24
                                    from: 0
                                    to: 1
                                    enabled: true
                                    live: true
                                    onMoved: valueField.text = root.formatParameterValue(
                                                 modelData, root.normalizeParameterValue(
                                                     modelData,
                                                     root.sliderToParameter(modelData, value)))
                                    onPressedChanged: {
                                        if (!pressed) {
                                            var adjusted = root.normalizeParameterValue(
                                                modelData,
                                                root.sliderToParameter(modelData, value))
                                            valueField.text = root.formatParameterValue(modelData,
                                                                                        adjusted)
                                            root.editor.setParameterValueById(paramCard.parameterId,
                                                                              adjusted)
                                        }
                                    }

                                    WheelHandler {
                                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                                        onWheel: function(event) {
                                            var direction = event.angleDelta.y >= 0 ? 1 : -1
                                            var nextPosition = Math.max(0, Math.min(1,
                                                valueSlider.value + direction * 0.02))
                                            var adjusted = root.normalizeParameterValue(
                                                modelData,
                                                root.sliderToParameter(modelData, nextPosition))
                                            valueField.text = root.formatParameterValue(modelData,
                                                                                        adjusted)
                                            root.editor.setParameterValueById(paramCard.parameterId,
                                                                              adjusted)
                                            event.accepted = true
                                        }
                                    }

                                    background: Rectangle {
                                        x: valueSlider.leftPadding
                                        y: valueSlider.topPadding + valueSlider.availableHeight / 2 - height / 2
                                        width: valueSlider.availableWidth
                                        height: 5
                                        radius: 3
                                        color: root.de.border
                                        Rectangle {
                                            width: valueSlider.visualPosition * parent.width
                                            height: parent.height
                                            radius: parent.radius
                                            color: root.de.accent
                                        }
                                    }
                                    handle: Rectangle {
                                        x: valueSlider.leftPadding + valueSlider.visualPosition
                                           * (valueSlider.availableWidth - width)
                                        y: valueSlider.topPadding + valueSlider.availableHeight / 2 - height / 2
                                        implicitWidth: 14
                                        implicitHeight: 20
                                        radius: 4
                                        color: root.de.accent
                                        border.color: root.de.darkTheme ? "#78BFE8" : "#176092"
                                    }
                                }
                                ComboBox {
                                    id: magnitudeCombo
                                    Layout.preferredWidth: 62
                                    model: ["P", "T", "G", "M", "k", "", "m", "μ", "n"]
                                    currentIndex: {
                                        var absolute = Math.abs(Number(modelData.value))
                                        if (absolute >= 1e15) return 0
                                        if (absolute >= 1e12) return 1
                                        if (absolute >= 1e9) return 2
                                        if (absolute >= 1e6) return 3
                                        if (absolute >= 1e3) return 4
                                        if (absolute >= 1) return 5
                                        if (absolute >= 1e-3) return 6
                                        if (absolute >= 1e-6) return 7
                                        return 8
                                    }
                                }

                                Binding {
                                    target: valueSlider
                                    property: "value"
                                    value: root.parameterToSlider(root.parameterRowById(
                                                                      paramCard.parameterId)
                                                                  || modelData)
                                    when: !valueSlider.pressed
                                    restoreMode: Binding.RestoreNone
                                }

                                Label { text: qsTr("下限"); font.pixelSize: root.de.fontSmall; color: root.de.textDim }
                                TextField {
                                    id: lowerField
                                    Layout.fillWidth: true
                                    font.pixelSize: root.de.fontSmall
                                    enabled: !!modelData.lower_enabled
                                    Component.onCompleted: root.refreshLimitField(lowerField,
                                                                                paramCard.parameterId,
                                                                                "lower_limit",
                                                                                "lower_enabled")
                                    onActiveFocusChanged: {
                                        if (activeFocus || !modelData.lower_enabled)
                                            return
                                        var row = root.parameterRowById(paramCard.parameterId) || modelData
                                        var v = root.normalizeParameterValue(row, parseFloat(text))
                                        if (isFinite(v))
                                            root.editor.setParameterLowerLimit(index, v, true)
                                    }
                                    onAccepted: {
                                        if (!modelData.lower_enabled)
                                            return
                                        var v = root.normalizeParameterValue(modelData,
                                                                             parseFloat(text))
                                        if (isFinite(v))
                                            root.editor.setParameterLowerLimit(index, v, true)
                                    }
                                }
                                CheckBox {
                                    checked: !!modelData.lower_enabled
                                    text: "E"
                                    onToggled: {
                                        var lim = parseFloat(lowerField.text)
                                        if (isNaN(lim)) lim = Number(modelData.lower_limit)
                                        if (!isFinite(lim)) lim = 0
                                        root.editor.setParameterLowerLimit(index, lim, checked)
                                    }
                                    ToolTip.visible: hovered
                                    ToolTip.text: qsTr("启用下限")
                                }

                                Label { text: qsTr("上限"); font.pixelSize: root.de.fontSmall; color: root.de.textDim }
                                TextField {
                                    id: upperField
                                    Layout.fillWidth: true
                                    font.pixelSize: root.de.fontSmall
                                    enabled: !!modelData.upper_enabled
                                    Component.onCompleted: root.refreshLimitField(upperField,
                                                                                paramCard.parameterId,
                                                                                "upper_limit",
                                                                                "upper_enabled")
                                    onActiveFocusChanged: {
                                        if (activeFocus || !modelData.upper_enabled)
                                            return
                                        var row = root.parameterRowById(paramCard.parameterId) || modelData
                                        var v = root.normalizeParameterValue(row, parseFloat(text))
                                        if (isFinite(v))
                                            root.editor.setParameterUpperLimit(index, v, true)
                                    }
                                    onAccepted: {
                                        if (!modelData.upper_enabled)
                                            return
                                        var v = root.normalizeParameterValue(modelData,
                                                                             parseFloat(text))
                                        if (isFinite(v))
                                            root.editor.setParameterUpperLimit(index, v, true)
                                    }
                                }
                                CheckBox {
                                    checked: !!modelData.upper_enabled
                                    text: "E"
                                    onToggled: {
                                        var lim = parseFloat(upperField.text)
                                        if (isNaN(lim)) lim = Number(modelData.upper_limit)
                                        if (!isFinite(lim)) lim = root.sliderUpper(modelData)
                                        root.editor.setParameterUpperLimit(index, lim, checked)
                                    }
                                    ToolTip.visible: hovered
                                    ToolTip.text: qsTr("启用上限")
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Item { Layout.fillWidth: true }
                                EisCircuitEditorButton {
                                    Layout.preferredWidth: 72
                                    style: root.de
                                    compact: true
                                    text: qsTr("重置")
                                    onClicked: root.editor.resetParameter(index)
                                }
                            }

                            Connections {
                                target: root.editor
                                function onParametersChanged() {
                                    root.refreshValueField(valueField, paramCard.parameterId)
                                    root.refreshLimitField(lowerField, paramCard.parameterId,
                                                           "lower_limit", "lower_enabled")
                                    root.refreshLimitField(upperField, paramCard.parameterId,
                                                           "upper_limit", "upper_enabled")
                                }
                                function onParameterValuesChanged() {
                                    root.refreshValueField(valueField, paramCard.parameterId)
                                    root.refreshLimitField(lowerField, paramCard.parameterId,
                                                           "lower_limit", "lower_enabled")
                                    root.refreshLimitField(upperField, paramCard.parameterId,
                                                           "upper_limit", "upper_enabled")
                                }
                            }

                        }
                    }
                }
            }
        }
    }
}
