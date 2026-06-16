import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.ExperimentsSeq 1.0

Rectangle {
    id: sectionBlock
    property var host
    property string title: ""
    property string iconName: "settings"
    default property alias content: sectionCol.data

    Layout.fillWidth: true
    implicitHeight: sectionCol.implicitHeight + 40
    radius: EsDialogTheme.dialogRadius
    color: host ? host.sectionBg : EsDialogTheme.sectionBg
    border.width: 1
    border.color: host ? host.borderColor : EsDialogTheme.borderColor

    ColumnLayout {
        id: sectionCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 20
        spacing: 16

        RowLayout {
            spacing: 8
            SVG { width: 20; height: 20; iconName: sectionBlock.iconName; iconColor: host ? host.primaryColor : EsDialogTheme.primaryColor }
            Label {
                text: sectionBlock.title
                font.pixelSize: 16
                font.weight: Font.Medium
                color: host ? host.fgColor : EsDialogTheme.fgColor
            }
        }
    }
}
