import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Ms.DataProcessing 1.0

Column {
    id: root
    property string title: ""
    property var rows: []
    spacing: DpMetrics.spacingNone
    padding: DpMetrics.spacingLg

    Label {
        visible: root.title.length > 0
        width: parent.width - root.padding * 2
        text: root.title
        color: DpTheme.textMuted
        font.pixelSize: DpTypography.bodySmall
        wrapMode: Text.WordWrap
        bottomPadding: DpMetrics.spacingSm
    }

    Repeater {
        model: root.rows || []

        delegate: Rectangle {
            required property var modelData
            width: root.width - root.padding * 2
            height: DpMetrics.keyValueRowHeight
            color: "transparent"

            RowLayout {
                anchors.fill: parent
                spacing: DpMetrics.spacingSm

                Label {
                    Layout.fillWidth: true
                    text: modelData.label
                    color: DpTheme.textMuted
                    elide: Text.ElideRight
                    font.pixelSize: DpTypography.bodySmall
                }
                Label {
                    text: modelData.value
                    color: DpTheme.text
                    font.pixelSize: DpTypography.bodySmall
                    font.family: DpTypography.monoFamily
                }
            }

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: DpMetrics.dividerSize
                color: DpTheme.rowDivider
            }
        }
    }
}
