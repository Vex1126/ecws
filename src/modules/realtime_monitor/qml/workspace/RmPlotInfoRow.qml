import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.RealtimeMonitor 1.0

RowLayout {
    id: root
    Layout.fillWidth: true
    Layout.leftMargin: 12
    Layout.rightMargin: 12
    Layout.topMargin: dense ? 2 : 4
    Layout.bottomMargin: dense ? 2 : 4
    spacing: 8

    property string label: ""
    property string value: "—"
    property bool accent: false
    property bool dense: false

    Label {
        Layout.fillWidth: true
        text: root.label
        font.pixelSize: 11
        color: RmDialogTheme.mutedColor
        elide: Text.ElideRight
    }
    Label {
        text: root.value
        font.pixelSize: 11
        font.family: "Consolas, monospace"
        font.weight: root.accent ? Font.Medium : Font.Normal
        color: root.accent ? RmDialogTheme.primaryColor : RmDialogTheme.fgColor
        horizontalAlignment: Text.AlignRight
    }
}
