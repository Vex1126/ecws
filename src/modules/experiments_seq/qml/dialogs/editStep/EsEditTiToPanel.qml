import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    property var host

    Layout.fillWidth: true
    spacing: 16

    Label { text: qsTr("触发类型"); font.pixelSize: 14; color: host.fgColor }
    ComboBox {
        id: triggerTypeCombo
        Layout.fillWidth: true
        model: [ { t: qsTr("TI 输入触发"), v: "TI" }, { t: qsTr("TO 输出触发"), v: "TO" } ]
        textRole: "t"
        valueRole: "v"
        onActivated: host.patchConfig({ triggerType: currentValue })
        Connections {
            target: host
            function onConfigReset() {
                triggerTypeCombo.currentIndex = host.num("triggerType", "TI") === "TO" ? 1 : 0
            }
        }
    }
    Label { text: qsTr("TTL电平"); font.pixelSize: 14; color: host.fgColor }
    ComboBox {
        id: ttlLevelCombo
        Layout.fillWidth: true
        model: [ { t: qsTr("高电平"), v: "high" }, { t: qsTr("低电平"), v: "low" } ]
        textRole: "t"
        valueRole: "v"
        onActivated: host.patchConfig({ ttlLevel: currentValue })
        Connections {
            target: host
            function onConfigReset() {
                ttlLevelCombo.currentIndex = host.num("ttlLevel", "high") === "low" ? 1 : 0
            }
        }
    }
}
