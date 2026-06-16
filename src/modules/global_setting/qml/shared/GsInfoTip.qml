import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.GlobalSetting 1.0

Rectangle {
    id: root

    property string text: ""

    radius: GsDialogTheme.dialogRadius
    color: GsDialogTheme.accentTint
    border.width: 1
    border.color: GsDialogTheme.accentBorder
    implicitWidth: tipRow.implicitWidth + 24
    implicitHeight: tipRow.implicitHeight + 24

    RowLayout {
        id: tipRow
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        SVG {
            Layout.alignment: Qt.AlignTop
            Layout.topMargin: 2
            width: 16
            height: 16
            iconName: "info"
            iconColor: GsDialogTheme.accentColor
            strokeWidth: GsDialogTheme.iconStrokeWidth
        }

        Label {
            Layout.fillWidth: true
            text: root.text
            wrapMode: Text.WordWrap
            font.pixelSize: 12
            color: GsDialogTheme.accentColor
        }
    }
}
