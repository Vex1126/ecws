import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Item {
    id: root

    property real value: 0
    property real minimum: 0
    property real maximum: 100
    /// 实数步长；内部会换算为整数格点，步长小于 1/scale 时上取为最小一格
    property real stepSize: 1
    /// 小数位数：0=整数；1…8=按位小数，内部以「标度整型 + textFromValue」实现
    property int decimals: 2
    property string suffix: ""
    property string label: ""
    property bool enabled: true
    // 与 ThemeManager.applyTheme 搭配，供展示预览随主题切换
    property color labelTextColor: "#cccccc"
    property color fieldBackground: "#3a3a3a"
    property color fieldBorderColor: "#505050"
    property color stepperBackground: "#4a4a4a"
    property color stepperSymbolColor: "#ffffff"

    readonly property int _scale: {
        var d = Math.max(0, Math.min(8, root.decimals))
        var s = 1
        for (var i = 0; i < d; i++)
            s *= 10
        return s
    }

    function _realToSpin(r) {
        return Math.round(r * root._scale)
    }
    function _spinToReal(i) {
        return i / root._scale
    }
    function _clampReal(r) {
        return Math.min(root.maximum, Math.max(root.minimum, r))
    }
    function _pushSpin() {
        if (!spinBox)
            return
        var t = root._realToSpin(root._clampReal(root.value))
        t = Math.min(spinBox.to, Math.max(spinBox.from, t))
        if (spinBox.value !== t)
            spinBox.value = t
    }

    width: 200
    height: 60

    Component.onCompleted: _pushSpin()

    Column {
        anchors.fill: parent
        spacing: 8

        Text {
            id: labelText
            text: root.label
            visible: root.label !== ""
            font.pixelSize: 14
            color: root.labelTextColor
        }

        RowLayout {
            id: inputRow
            width: parent.width
            height: 36
            spacing: 8

            // Qt 6 SpinBox 为整型 from/to；小数以 ×10^decimals 标度为整数
            SpinBox {
                id: spinBox
                Layout.fillWidth: true
                Layout.preferredHeight: 36
                editable: true
                from: Math.floor(root.minimum * root._scale + 1e-8)
                to: Math.ceil(root.maximum * root._scale - 1e-8)
                stepSize: Math.max(1, Math.round(root.stepSize * root._scale + 1e-8))
                enabled: root.enabled

                font.pixelSize: 14

                textFromValue: function (v) {
                    var r = v / root._scale
                    var body
                    if (root.decimals > 0)
                        body = r.toFixed(root.decimals)
                    else
                        body = String(Math.round(r))
                    if (root.suffix.length > 0)
                        return body + (body.length > 0 && !/^\s/.test(root.suffix) ? " " : "") + root.suffix
                    return body
                }
                valueFromText: function (t) {
                    if (t === undefined || t === null)
                        return spinBox.value
                    var s = String(t).replace(/,/g, ".")
                    s = s.trim()
                    if (root.suffix.length > 0) {
                        if (s.length >= root.suffix.length
                                && s.substring(s.length - root.suffix.length) === root.suffix) {
                            s = s.substring(0, s.length - root.suffix.length).trim()
                        }
                    }
                    if (s === "" || s === "-")
                        return spinBox.value
                    var y = parseFloat(s)
                    if (isNaN(y))
                        return spinBox.value
                    y = root._clampReal(y)
                    return root._realToSpin(y)
                }

                background: Rectangle {
                    color: root.fieldBackground
                    border.color: root.enabled ? root.fieldBorderColor : "#404040"
                    border.width: 1
                    radius: 4
                }

                up.indicator: Rectangle {
                    width: 16
                    height: 16
                    color: root.stepperBackground
                    radius: 2
                    Text {
                        anchors.centerIn: parent
                        text: "+"
                        font.pixelSize: 12
                        color: root.stepperSymbolColor
                    }
                }
                down.indicator: Rectangle {
                    width: 16
                    height: 16
                    color: root.stepperBackground
                    radius: 2
                    Text {
                        anchors.centerIn: parent
                        text: "−"
                        font.pixelSize: 12
                        color: root.stepperSymbolColor
                    }
                }

                onValueChanged: {
                    root.value = root._spinToReal(value)
                }
            }
        }
    }

    onValueChanged: _pushSpin()
    onMinimumChanged: {
        if (value < minimum)
            value = minimum
        _pushSpin()
    }
    onMaximumChanged: {
        if (value > maximum)
            value = maximum
        _pushSpin()
    }
    onDecimalsChanged: _pushSpin()
}
