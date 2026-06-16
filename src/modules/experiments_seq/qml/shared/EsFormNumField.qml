import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Ms.ExperimentsSeq 1.0

ColumnLayout {
    id: nf
    property var host
    property string label: ""
    property string hint: ""
    property string unit: ""
    property string configKey: ""
    property real defaultValue: 0
    property real minimumValue: 0
    property real maximumValue: 9999
    property bool isFloat: false
    property bool fieldEnabled: true

    Layout.fillWidth: true
    spacing: 8

    Label {
        Layout.fillWidth: true
        text: nf.label
        font.pixelSize: 13
        color: host ? host.fgColor : EsDialogTheme.fgColor
        wrapMode: Text.WordWrap
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        TextField {
            id: nfField
            Layout.fillWidth: true
            enabled: nf.fieldEnabled
            opacity: nf.fieldEnabled ? 1.0 : 0.4
            font.pixelSize: 14
            color: host ? host.fgColor : EsDialogTheme.fgColor
            padding: 8
            leftPadding: 16
            rightPadding: 16
            selectByMouse: true
            background: Rectangle {
                radius: 8
                border.width: 1
                border.color: nfField.activeFocus ? (host ? host.primaryColor : EsDialogTheme.primaryColor) : (host ? host.borderColor : EsDialogTheme.borderColor)
                color: "#FFFFFF"
            }
            function display() {
                var v = host.num(nf.configKey, nf.defaultValue)
                nfField.text = nf.isFloat ? String(v) : String(Math.round(v))
            }
            function commit() {
                var n = nf.isFloat ? parseFloat(text) : parseInt(text, 10)
                if (isNaN(n))
                    n = nf.defaultValue
                n = Math.max(nf.minimumValue, Math.min(nf.maximumValue, n))
                var patch = {}
                patch[nf.configKey] = n
                host.patchConfig(patch)
                text = nf.isFloat ? String(n) : String(Math.round(n))
            }
            onEditingFinished: commit()
            onAccepted: commit()
            Component.onCompleted: display()
            Connections { target: host; function onConfigReset() { nfField.display() } }
        }
        Label {
            visible: nf.unit.length > 0
            text: nf.unit
            font.pixelSize: 13
            color: host ? host.mutedColor : EsDialogTheme.mutedColor
            Layout.preferredWidth: nf.unit.length > 2 ? 40 : 32
        }
    }
    Label {
        visible: nf.hint.length > 0
        Layout.fillWidth: true
        text: nf.hint
        font.pixelSize: 11
        color: host ? host.mutedColor : EsDialogTheme.mutedColor
        wrapMode: Text.WordWrap
    }
}
