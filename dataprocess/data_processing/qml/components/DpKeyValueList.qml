import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Ms.DataProcessing 1.0

Column {
    id: root
    property string title: ""
    property var rows: []
    spacing: 0
    padding: 12

    Label {
        visible: root.title.length > 0
        width: parent.width - root.padding * 2
        text: root.title
        color: DpTheme.textMuted
        font.pixelSize: 11
        wrapMode: Text.WordWrap
        bottomPadding: 8
    }

    Repeater {
        model: root.rows || []

        delegate: Rectangle {
            required property var modelData
            width: root.width - root.padding * 2
            height: 31
            color: "transparent"

            RowLayout {
                anchors.fill: parent
                spacing: 8

                Label {
                    Layout.fillWidth: true
                    text: modelData.label
                    color: DpTheme.textMuted
                    elide: Text.ElideRight
                    font.pixelSize: 11
                }
                Label {
                    text: modelData.value
                    color: DpTheme.text
                    font.pixelSize: 11
                    font.family: "Consolas"
                }
            }

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1
                color: "#EEF1F6"
            }
        }
    }
}
