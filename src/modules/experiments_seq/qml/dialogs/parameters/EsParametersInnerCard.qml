import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.ExperimentsSeq 1.0

Rectangle {
    property var host
    default property alias content: innerCol.data

    Layout.fillWidth: true
    implicitHeight: innerCol.implicitHeight + 32
    radius: EsDialogTheme.dialogRadius
    color: EsDialogTheme.dialogBg
    border.width: 1
    border.color: host ? host.borderColor : EsDialogTheme.borderColor

    ColumnLayout {
        id: innerCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 16
        spacing: 12
    }
}
