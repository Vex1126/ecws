import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Ms.DataProcessing 1.0

Flickable {
    id: root
    signal fileClicked(string fileId)
    property var files: []
    property string selectedFile: ""
    property var selectedFiles: []
    property bool multiSelect: false

    implicitHeight: DpMetrics.choiceListHeight
    clip: true
    contentWidth: width
    contentHeight: fileColumn.implicitHeight
    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

    function selected(fileId) {
        return multiSelect ? selectedFiles.indexOf(fileId) >= 0 : selectedFile === fileId
    }

    Column {
        id: fileColumn
        width: parent.width
        spacing: DpMetrics.spacingXs

        Repeater {
            model: root.files

            delegate: Rectangle {
                required property var modelData
                width: fileColumn.width
                height: DpMetrics.choiceRowHeight
                radius: DpMetrics.radiusLg
                color: root.selected(modelData.id) ? DpTheme.selected : (choiceMouse.containsMouse ? DpTheme.muted : DpTheme.card)
                border.color: root.selected(modelData.id) ? DpTheme.primary : DpTheme.border
                border.width: DpMetrics.borderWidth

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: DpMetrics.spacingMd
                    anchors.rightMargin: DpMetrics.spacingMd
                    spacing: DpMetrics.spacingSm

                    Rectangle {
                        visible: root.multiSelect
                        Layout.preferredWidth: DpMetrics.checkboxSize
                        Layout.preferredHeight: DpMetrics.checkboxSize
                        radius: DpMetrics.radiusSm
                        color: root.selected(modelData.id) ? DpTheme.primary : "transparent"
                        border.color: root.selected(modelData.id) ? DpTheme.primary : DpTheme.border
                        Label {
                            anchors.centerIn: parent
                            text: "✓"
                            visible: root.selected(modelData.id)
                            color: DpTheme.white
                            font.pixelSize: DpTypography.caption
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: DpMetrics.fileDotSize
                        Layout.preferredHeight: DpMetrics.fileDotSize
                        radius: DpMetrics.radiusXs
                        color: DataProcessingService.extensionColor(modelData.ext)
                    }
                    Label {
                        Layout.fillWidth: true
                        text: modelData.name
                        color: DpTheme.text
                        elide: Text.ElideRight
                        font.pixelSize: DpTypography.body
                    }
                    Label {
                        text: "." + modelData.ext
                        color: DpTheme.textMuted
                        font.pixelSize: DpTypography.caption
                    }
                }

                MouseArea {
                    id: choiceMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.fileClicked(modelData.id)
                }
            }
        }
    }
}
