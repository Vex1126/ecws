import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.ExperimentsSeq 1.0

ColumnLayout {
    property var host
    property string label: ""
    property string subLabel: ""
    property string configKey: ""
    property var options: []
    property string defaultValue: "自动"

    Layout.fillWidth: true
    spacing: 8

    Label {
        Layout.fillWidth: true
        text: subLabel.length > 0 ? (label + " " + subLabel) : label
        font.pixelSize: 13
        color: host ? host.fgColor : EsDialogTheme.fgColor
        wrapMode: Text.WordWrap
    }
    ComboBox {
        Layout.fillWidth: true
        model: options
        currentIndex: Math.max(0, options.indexOf(host.num(configKey, defaultValue)))
        onActivated: {
            var patch = {}
            patch[configKey] = currentText
            host.patchConfig(patch)
        }
        Connections {
            target: host
            function onConfigReset() {
                currentIndex = Math.max(0, options.indexOf(host.num(configKey, defaultValue)))
            }
        }
    }
}
