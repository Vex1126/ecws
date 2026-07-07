import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.ExperimentsSeq 1.0

Rectangle {
    id: card
    property var host
    property string title: ""
    property bool emphasizeTitle: false
    default property alias content: cardCol.data

    Layout.fillWidth: true
    implicitHeight: cardCol.implicitHeight + 32
    radius: EsDialogTheme.dialogRadius
    color: host ? host.sectionBg : EsDialogTheme.sectionBg
    border.width: 1
    border.color: host ? host.borderColor : EsDialogTheme.borderColor

    ColumnLayout {
        id: cardCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 16
        spacing: 16

        Label {
            visible: card.title.length > 0
            text: card.title
            font.pixelSize: card.emphasizeTitle ? 14 : 12
            font.weight: card.emphasizeTitle ? Font.Medium : Font.Normal
            color: card.emphasizeTitle ? (host ? host.fgColor : EsDialogTheme.fgColor) : "#991D2129"
        }
    }
}
