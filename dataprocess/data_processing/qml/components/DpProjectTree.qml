import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Ms.DataProcessing 1.0

Rectangle {
    id: root
    color: DpTheme.card
    border.color: DpTheme.border
    border.width: DpMetrics.spacingNone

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
        width: DpMetrics.dividerSize
        color: DpTheme.border
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: DpMetrics.spacingNone

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: DpMetrics.sideHeaderHeight
            color: DpTheme.card
            border.color: DpTheme.border
            border.width: DpMetrics.spacingNone

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: DpMetrics.spacingLg
                anchors.rightMargin: DpMetrics.spacingMd
                spacing: DpMetrics.spacingSm

                Label {
                    text: qsTr("项目文件")
                    color: DpTheme.text
                    font.pixelSize: DpTypography.panelTitle
                    font.weight: Font.Medium
                }
                Item { Layout.fillWidth: true }
                Rectangle {
                    Layout.preferredWidth: DpMetrics.treeActionSize
                    Layout.preferredHeight: DpMetrics.treeActionSize
                    radius: DpMetrics.radiusLg - 1
                    color: openMouse.containsMouse ? DpTheme.muted : "transparent"
                    Label {
                        anchors.centerIn: parent
                        text: "📂"
                        font.pixelSize: DpTypography.folderIcon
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
                height: DpMetrics.dividerSize
                color: DpTheme.border
            }
        }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: width
            contentHeight: treeColumn.implicitHeight + DpMetrics.spacingSm
            boundsBehavior: Flickable.StopAtBounds

            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            Column {
                id: treeColumn
                width: parent.width
                topPadding: DpMetrics.spacingXxs

                Repeater {
                    model: DataProcessingService.projects()

                    delegate: Column {
                        required property var modelData
                        width: treeColumn.width

                        Rectangle {
                            width: parent.width
                            height: DpMetrics.treeFolderRowHeight
                            color: folderMouse.containsMouse ? DpTheme.muted
                                  : (root.openProjectId === modelData.id ? DpTheme.selectedSoft : "transparent")

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: DpMetrics.spacingMd
                                anchors.rightMargin: DpMetrics.spacingMd
                                spacing: DpMetrics.spacingXs

                                Label {
                                    text: root.expandedProjects[modelData.id] ? "⌄" : "›"
                                    color: DpTheme.textMuted
                                    font.pixelSize: DpTypography.folderIcon
                                }
                                Label {
                                    text: root.expandedProjects[modelData.id] ? "📂" : "📁"
                                    font.pixelSize: DpTypography.projectIcon
                                }
                                Label {
                                    Layout.fillWidth: true
                                    text: modelData.name
                                    elide: Text.ElideRight
                                    color: DpTheme.text
                                    font.pixelSize: DpTypography.panelTitle
                                }
                                Label {
                                    text: String(modelData.files.length)
                                    color: DpTheme.textMuted
                                    font.pixelSize: DpTypography.caption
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
                                height: DpMetrics.treeFileRowHeight
                                color: fileMouse.containsMouse ? DpTheme.muted
                                      : (root.isActive(modelData.id) ? DpTheme.selected : "transparent")

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: DpMetrics.tableIndexWidth
                                    anchors.rightMargin: DpMetrics.spacingMd
                                    spacing: DpMetrics.spacingSm

                                    Rectangle {
                                        Layout.preferredWidth: DpMetrics.fileDotSize
                                        Layout.preferredHeight: DpMetrics.fileDotSize
                                        radius: DpMetrics.radiusXs
                                        color: DataProcessingService.extensionColor(modelData.ext)
                                    }
                                    Label {
                                        Layout.fillWidth: true
                                        text: modelData.name
                                        elide: Text.ElideRight
                                        color: root.isActive(modelData.id) ? DpTheme.primary : DpTheme.text
                                        font.pixelSize: DpTypography.body
                                    }
                                    Label {
                                        text: "." + modelData.ext
                                        color: DataProcessingService.extensionColor(modelData.ext)
                                        font.pixelSize: DpTypography.tiny
                                        font.family: DpTypography.monoFamily
                                    }
                                    Rectangle {
                                        visible: root.isActive(modelData.id)
                                        Layout.preferredWidth: DpMetrics.activeDotSize
                                        Layout.preferredHeight: DpMetrics.activeDotSize
                                        radius: DpMetrics.radiusSm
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
            Layout.margins: DpMetrics.spacingLg
            text: qsTr("点击数据文件即可创建图形页面。绿色圆点表示该文件正在数据处理中。")
            wrapMode: Text.WordWrap
            color: DpTheme.textMuted
            font.pixelSize: DpTypography.caption
            lineHeight: 1.2
        }
    }
}
