import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Ms.ExperimentsSeq 1.0

CheckBox {
    id: control
    property var host
    readonly property real boxSize: 14

    Layout.preferredWidth: boxSize
    Layout.preferredHeight: boxSize
    Layout.alignment: Qt.AlignTop
    Layout.topMargin: 2
    spacing: 0
    padding: 0

    indicator: Item {
        implicitWidth: control.boxSize
        implicitHeight: control.boxSize
        x: control.leftPadding + (control.availableWidth - width) / 2
        y: control.topPadding + (control.availableHeight - height) / 2

        Rectangle {
            anchors.fill: parent
            radius: 3
            color: control.checked ? (host ? host.primaryColor : EsDialogTheme.primaryColor) : EsDialogTheme.dialogBg
            border.width: 1.5
            border.color: control.checked ? (host ? host.primaryColor : EsDialogTheme.primaryColor) : (host ? host.borderColor : EsDialogTheme.borderColor)
        }
        Label {
            anchors.centerIn: parent
            text: "\u2713"
            font.pixelSize: 10
            font.weight: Font.Bold
            color: "#FFFFFF"
            visible: control.checked
        }
    }

    contentItem: Item { implicitWidth: 0; implicitHeight: 0 }
}
