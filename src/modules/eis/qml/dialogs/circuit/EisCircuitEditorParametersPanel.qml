pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.EIS 1.0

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

    // DearEIS parameters.py SI_PREFIXES — slider is log10(mantissa) in [0, 3] × prefix.
    readonly property var siPrefixFactors: [
        1e30, 1e27, 1e24, 1e21, 1e18, 1e15, 1e12, 1e9, 1e6, 1e3, 1e0,
        1e-3, 1e-6, 1e-9, 1e-12, 1e-15, 1e-18, 1e-21, 1e-24, 1e-27, 1e-30
    ]
    readonly property var siPrefixLabels: [
        "Q", "R", "Y", "Z", "E", "P", "T", "G", "M", "k", "", "m", "μ", "n",
        "p", "f", "a", "z", "y", "r", "q"
    ]
    readonly property real valueSliderMin: 0
    readonly property real valueSliderMax: 3

    function prefixIndexForValue(absValue) {
        if (!isFinite(absValue) || absValue === 0)
            return 10
        var exponent = Math.floor(Math.log(Math.abs(absValue)) / Math.LN10)
        for (var i = 0; i < siPrefixFactors.length; ++i) {
            var factorExp = Math.floor(Math.log(siPrefixFactors[i]) / Math.LN10)
            if (exponent >= factorExp)
                return i
        }
        return 10
    }

    function toValueSlider(absValue, prefixIndex) {
        if (!isFinite(absValue) || absValue === 0)
            return valueSliderMin
        var idx = prefixIndex >= 0 ? prefixIndex : prefixIndexForValue(absValue)
        var factor = siPrefixFactors[idx]
        var pos = Math.log(Math.abs(absValue) / factor) / Math.LN10
        return Math.max(valueSliderMin, Math.min(valueSliderMax, pos))
    }

    function fromValueSlider(position, prefixIndex) {
        var idx = prefixIndex >= 0 ? prefixIndex : 10
        return Math.pow(10, position) * siPrefixFactors[idx]
    }

    function effectiveLowerLimit(parameter) {
        if (!parameter || !parameter.lower_enabled)
            return Number.NEGATIVE_INFINITY
        var value = Number(parameter.lower_limit)
        return isFinite(value) ? value : Number.NEGATIVE_INFINITY
    }

    function effectiveUpperLimit(parameter) {
        if (!parameter || !parameter.upper_enabled)
            return Number.POSITIVE_INFINITY
        var value = Number(parameter.upper_limit)
        return isFinite(value) ? value : Number.POSITIVE_INFINITY
    }

    function clampParameterValue(parameter, value) {
        var number = Number(value)
        if (!isFinite(number))
            return number
        var lower = effectiveLowerLimit(parameter)
        var upper = effectiveUpperLimit(parameter)
        if (number < lower) {
            if (upper > 0 && lower === 0 && !isFinite(upper))
                number = 1
            else if (upper > 0 && lower === 0)
                number = Math.min(1, upper / 2)
            else
                number = lower
        } else if (number > upper) {
            if (lower < 0 && upper === 0 && !isFinite(lower))
                number = -1
            else if (lower < 0 && upper === 0)
                number = Math.max(-1, lower / 2)
            else
                number = upper
        }
        return number
    }

    function signedSliderValue(parameter, position, prefixIndex) {
        var magnitude = fromValueSlider(position, prefixIndex)
        var current = Number(parameter && parameter.value !== undefined ? parameter.value : 0)
        return current < 0 ? -magnitude : magnitude
    }

    function applySliderValue(paramId, parameter, position, prefixIndex, valueField) {
        if (!paramId || !parameter || !root.editor)
            return
        var adjusted = root.clampParameterValue(
            parameter,
            root.normalizeParameterValue(parameter,
                                        root.signedSliderValue(parameter, position, prefixIndex)))
        if (!root.editor.setParameterValueById(String(paramId), adjusted))
            return
        var saved = root.parameterRowById(paramId) || parameter
        if (valueField)
            valueField.text = root.formatParameterValue(saved, adjusted)
    }

    function syncSliderControls(slider, combo, paramId, force) {
        if (!slider || !combo || !paramId)
            return
        if (!force && slider.pressed)
            return
        var row = root.parameterRowById(paramId)
        if (!row || row.value === undefined)
            return
        var absValue = Math.abs(Number(row.value))
        var prefixIndex = root.prefixIndexForValue(absValue)
        if (combo.currentIndex !== prefixIndex)
            combo.currentIndex = prefixIndex
        var pos = root.toValueSlider(absValue, prefixIndex)
        if (Math.abs(slider.value - pos) > 0.0001)
            slider.value = pos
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
        v = root.clampParameterValue(row, v)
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
                                    from: root.valueSliderMin
                                    to: root.valueSliderMax
                                    stepSize: 0.01
                                    enabled: true
                                    live: true
                                    onMoved: {
                                        var row = root.parameterRowById(paramCard.parameterId) || modelData
                                        var preview = root.clampParameterValue(
                                            row,
                                            root.normalizeParameterValue(
                                                row,
                                                root.signedSliderValue(row, value,
                                                                       magnitudeCombo.currentIndex)))
                                        valueField.text = root.formatParameterValue(row, preview)
                                    }
                                    onPressedChanged: {
                                        if (!pressed) {
                                            var row = root.parameterRowById(paramCard.parameterId) || modelData
                                            root.applySliderValue(paramCard.parameterId, row, value,
                                                                  magnitudeCombo.currentIndex,
                                                                  valueField)
                                            root.syncSliderControls(valueSlider, magnitudeCombo,
                                                                    paramCard.parameterId, true)
                                        }
                                    }

                                    Component.onCompleted: root.syncSliderControls(
                                        valueSlider, magnitudeCombo, paramCard.parameterId, true)

                                    WheelHandler {
                                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                                        onWheel: function(event) {
                                            var direction = event.angleDelta.y >= 0 ? 1 : -1
                                            var nextPosition = Math.max(root.valueSliderMin,
                                                Math.min(root.valueSliderMax,
                                                    valueSlider.value + direction * 0.05))
                                            valueSlider.value = nextPosition
                                            var row = root.parameterRowById(paramCard.parameterId) || modelData
                                            root.applySliderValue(paramCard.parameterId, row,
                                                                  nextPosition,
                                                                  magnitudeCombo.currentIndex,
                                                                  valueField)
                                            root.syncSliderControls(valueSlider, magnitudeCombo,
                                                                    paramCard.parameterId, true)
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
                                    model: root.siPrefixLabels
                                    onActivated: {
                                        var row = root.parameterRowById(paramCard.parameterId) || modelData
                                        root.applySliderValue(paramCard.parameterId, row,
                                                              valueSlider.value, currentIndex,
                                                              valueField)
                                        root.syncSliderControls(valueSlider, magnitudeCombo,
                                                                paramCard.parameterId, true)
                                    }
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
                                        var row = root.parameterRowById(paramCard.parameterId) || modelData
                                        var lim
                                        if (checked) {
                                            lim = Number(row.default_lower_limit !== undefined
                                                         ? row.default_lower_limit : row.lower_limit)
                                            if (!isFinite(lim)) lim = 0
                                        } else {
                                            lim = Number(row.lower_limit)
                                            if (!isFinite(lim)) lim = 0
                                        }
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
                                        var row = root.parameterRowById(paramCard.parameterId) || modelData
                                        var lim
                                        if (checked) {
                                            lim = Number(row.default_upper_limit !== undefined
                                                         ? row.default_upper_limit : row.upper_limit)
                                            if (!isFinite(lim)) lim = 1e300
                                        } else {
                                            lim = Number(row.upper_limit)
                                            if (!isFinite(lim)) lim = 1e300
                                        }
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
                                    root.syncSliderControls(valueSlider, magnitudeCombo,
                                                            paramCard.parameterId, false)
                                }
                                function onParameterValuesChanged() {
                                    root.refreshValueField(valueField, paramCard.parameterId)
                                    root.refreshLimitField(lowerField, paramCard.parameterId,
                                                           "lower_limit", "lower_enabled")
                                    root.refreshLimitField(upperField, paramCard.parameterId,
                                                           "upper_limit", "upper_enabled")
                                    root.syncSliderControls(valueSlider, magnitudeCombo,
                                                            paramCard.parameterId, false)
                                }
                            }

                        }
                    }
                }
            }
        }
    }
}
