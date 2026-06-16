import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var host
    property var step: null

    Layout.fillWidth: true
    spacing: 16

    function commit() {
        waitTimeField.commitWaitTime()
    }

    Label { text: qsTr("等待时间（秒）"); font.pixelSize: 14; color: host.fgColor }
    TextField {
        id: waitTimeField
        Layout.fillWidth: true
        font.pixelSize: 14
        color: host.fgColor
        padding: 8
        leftPadding: 16
        rightPadding: 16
        selectByMouse: true
        inputMethodHints: Qt.ImhDigitsOnly
        validator: IntValidator { bottom: 0; top: 99999 }
        background: Rectangle {
            radius: 8
            border.width: 1
            border.color: waitTimeField.activeFocus ? host.primaryColor : host.borderColor
            color: "#FFFFFF"
        }
        function commitWaitTime() {
            var n = parseInt(text, 10)
            if (isNaN(n))
                n = 0
            n = Math.max(0, Math.min(99999, n))
            text = String(n)
            host.patchConfig({ waitTime: n })
        }
        onEditingFinished: commitWaitTime()
        onAccepted: commitWaitTime()
        Connections {
            target: host
            function onConfigReset() {
                waitTimeField.text = String(host.num("waitTime", 5))
            }
        }
    }

    Label { text: qsTr("等待条件（可选）"); font.pixelSize: 14; color: host.fgColor }
    ComboBox {
        id: waitConditionCombo
        Layout.fillWidth: true
        model: [ { t: qsTr("定时等待"), v: "time" }, { t: qsTr("等待前序稳定"), v: "stable" } ]
        textRole: "t"
        valueRole: "v"
        onActivated: host.patchConfig({ waitCondition: currentValue })
        Connections {
            target: host
            function onConfigReset() {
                waitConditionCombo.currentIndex = host.num("waitCondition", "time") === "stable" ? 1 : 0
            }
        }
    }
}
