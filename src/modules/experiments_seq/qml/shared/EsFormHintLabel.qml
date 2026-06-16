import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Ms.ExperimentsSeq 1.0

Label {
    property var host
    Layout.fillWidth: true
    font.pixelSize: 12
    color: host ? host.mutedColor : EsDialogTheme.mutedColor
    wrapMode: Text.WordWrap
}
