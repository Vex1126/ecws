import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Ms.DataProcessing 1.0

Rectangle {
    id: root
    color: DpTheme.card
    border.color: DpTheme.border
    border.width: 0

    signal fileActivated(var file)
    property var activeFileIds: ({})
    property string openProjectId: "proj-1"
    property var expandedProjects: ({ "proj-1": true })

    function toggleProject(projectId) {
        var next = {}
        for (var key in expandedProjects)
            next[key] = expandedProjects[key]
        next[projectId] = !next[projectId]
        expandedProjects = next
        openProjectId = projectId
    }

    function isActive(fileId) {
        return !!activeFileIds[fileId]
    }

    Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 1
        color: DpTheme.border
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 46
            color: DpTheme.card
            border.color: DpTheme.border
            border.width: 0

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 10
                spacing: 8

                Label {
                    text: qsTr("项目文件")
                    color: DpTheme.text
                    font.pixelSize: 13
                    font.weight: Font.Medium
                }
                Item { Layout.fillWidth: true }
                Rectangle {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 7
                    color: openMouse.containsMouse ? DpTheme.muted : "transparent"
                    Label {
                        anchors.centerIn: parent
                        text: "📂"
                        font.pixelSize: 15
                    }
                    MouseArea {
                        id: openMouse
                        anchors.fill: parent
                        hoverEnabled: true
                    }
                    ToolTip.visible: openMouse.containsMouse
                    ToolTip.text: qsTr("打开项目文件夹")
                }
            }

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1
                color: DpTheme.border
            }
        }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: width
            contentHeight: treeColumn.implicitHeight + 8
            boundsBehavior: Flickable.StopAtBounds

            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            Column {
                id: treeColumn
                width: parent.width
                topPadding: 4

                Repeater {
                    model: DataProcessingService.projects()

                    delegate: Column {
                        required property var modelData
                        width: treeColumn.width

                        Rectangle {
                            width: parent.width
                            height: 36
                            color: folderMouse.containsMouse ? DpTheme.muted
                                  : (root.openProjectId === modelData.id ? "#F7FAFF" : "transparent")

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 6

                                Label {
                                    text: root.expandedProjects[modelData.id] ? "⌄" : "›"
                                    color: DpTheme.textMuted
                                    font.pixelSize: 15
                                }
                                Label {
                                    text: root.expandedProjects[modelData.id] ? "📂" : "📁"
                                    font.pixelSize: 14
                                }
                                Label {
                                    Layout.fillWidth: true
                                    text: modelData.name
                                    elide: Text.ElideRight
                                    color: DpTheme.text
                                    font.pixelSize: 13
                                }
                                Label {
                                    text: String(modelData.files.length)
                                    color: DpTheme.textMuted
                                    font.pixelSize: 10
                                }
                            }

                            MouseArea {
                                id: folderMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.toggleProject(modelData.id)
                            }
                        }

                        Repeater {
                            model: root.expandedProjects[modelData.id] ? modelData.files : []

                            delegate: Rectangle {
                                required property var modelData
                                width: treeColumn.width
                                height: 30
                                color: fileMouse.containsMouse ? DpTheme.muted
                                      : (root.isActive(modelData.id) ? "#F0F6FF" : "transparent")

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 34
                                    anchors.rightMargin: 10
                                    spacing: 8

                                    Rectangle {
                                        Layout.preferredWidth: 10
                                        Layout.preferredHeight: 10
                                        radius: 2
                                        color: DataProcessingService.extensionColor(modelData.ext)
                                    }
                                    Label {
                                        Layout.fillWidth: true
                                        text: modelData.name
                                        elide: Text.ElideRight
                                        color: root.isActive(modelData.id) ? DpTheme.primary : DpTheme.text
                                        font.pixelSize: 12
                                    }
                                    Label {
                                        text: "." + modelData.ext
                                        color: DataProcessingService.extensionColor(modelData.ext)
                                        font.pixelSize: 9
                                        font.family: "Consolas"
                                    }
                                    Rectangle {
                                        visible: root.isActive(modelData.id)
                                        Layout.preferredWidth: 6
                                        Layout.preferredHeight: 6
                                        radius: 3
                                        color: DpTheme.success
                                    }
                                }

                                MouseArea {
                                    id: fileMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.fileActivated(modelData)
                                }
                            }
                        }
                    }
                }
            }
        }

        Label {
            Layout.fillWidth: true
            Layout.margins: 12
            text: qsTr("点击数据文件即可创建图形页面。绿色圆点表示该文件正在数据处理中。")
            wrapMode: Text.WordWrap
            color: DpTheme.textMuted
            font.pixelSize: 10
            lineHeight: 1.2
        }
    }
}
