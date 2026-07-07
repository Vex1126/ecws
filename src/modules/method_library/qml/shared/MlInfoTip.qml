import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.MethodLibrary 1.0

Rectangle {
    id: root

    property string title: ""
    property var lines: []

    Layout.fillWidth: true
    radius: MlDialogTheme.dialogRadius
    color: MlDialogTheme.infoAccentTint
    border.width: 1
    border.color: MlDialogTheme.infoAccentBorder
    implicitHeight: tipCol.implicitHeight + 32

    Column {
        id: tipCol
        anchors.fill: parent
        anchors.margins: 16
        spacing: 4

        Label {
            visible: root.title.length > 0
            text: root.title
            font.pixelSize: 13
            font.weight: Font.Medium
            color: MlDialogTheme.infoAccentColor
        }

        Repeater {
            model: root.lines
            delegate: Label {
                required property var modelData
                text: "• " + String(modelData)
                font.pixelSize: 12
                color: MlDialogTheme.mutedColor
                wrapMode: Text.WordWrap
                width: tipCol.width
            }
        }
    }
}
