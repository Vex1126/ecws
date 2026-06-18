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

    implicitHeight: 230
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
        spacing: 6

        Repeater {
            model: root.files

            delegate: Rectangle {
                required property var modelData
                width: fileColumn.width
                height: 38
                radius: 8
                color: root.selected(modelData.id) ? "#F0F6FF" : (choiceMouse.containsMouse ? DpTheme.muted : DpTheme.card)
                border.color: root.selected(modelData.id) ? DpTheme.primary : DpTheme.border
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    Rectangle {
                        visible: root.multiSelect
                        Layout.preferredWidth: 14
                        Layout.preferredHeight: 14
                        radius: 3
                        color: root.selected(modelData.id) ? DpTheme.primary : "transparent"
                        border.color: root.selected(modelData.id) ? DpTheme.primary : DpTheme.border
                        Label {
                            anchors.centerIn: parent
                            text: "✓"
                            visible: root.selected(modelData.id)
                            color: "white"
                            font.pixelSize: 10
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 10
                        Layout.preferredHeight: 10
                        radius: 2
                        color: DataProcessingService.extensionColor(modelData.ext)
                    }
                    Label {
                        Layout.fillWidth: true
                        text: modelData.name
                        color: DpTheme.text
                        elide: Text.ElideRight
                        font.pixelSize: 12
                    }
                    Label {
                        text: "." + modelData.ext
                        color: DpTheme.textMuted
                        font.pixelSize: 10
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
