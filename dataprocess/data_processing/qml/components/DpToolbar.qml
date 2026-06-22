import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Ms.DataProcessing 1.0

Rectangle {
    id: root
    color: DpTheme.card
    border.color: DpTheme.border
    border.width: DpMetrics.spacingNone
    implicitHeight: DpMetrics.toolbarHeight

    signal toolTriggered(string toolId)
    property string label: ""
    property var tools: []
    property var activeTools: ({})
    property bool showTrailingActions: false

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: DpMetrics.spacingLg
        anchors.rightMargin: DpMetrics.spacingLg
        spacing: DpMetrics.spacingXs

        Label {
            text: root.label
            color: DpTheme.textMuted
            font.pixelSize: DpTypography.bodySmall
        }

        Repeater {
            model: root.tools

            delegate: Rectangle {
                required property var modelData
                Layout.preferredHeight: DpMetrics.toolbarButtonHeight
                Layout.preferredWidth: toolText.implicitWidth + DpMetrics.pageMargin
                radius: DpMetrics.radiusMd
                color: root.activeTools[modelData.id] ? DpTheme.selected
                      : (toolMouse.containsMouse ? DpTheme.muted : DpTheme.card)
                border.width: DpMetrics.borderWidth
                border.color: root.activeTools[modelData.id] ? DpTheme.primary : DpTheme.border

                Label {
                    id: toolText
                    anchors.centerIn: parent
                    text: modelData.label
                    color: root.activeTools[modelData.id] ? DpTheme.primary : DpTheme.text
                    font.pixelSize: DpTypography.bodySmall
                }

                MouseArea {
                    id: toolMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toolTriggered(modelData.id)
                }
            }
        }

        Item { Layout.fillWidth: true }

        Rectangle {
            visible: root.showTrailingActions
            Layout.preferredWidth: DpMetrics.toolbarActionWidth
            Layout.preferredHeight: DpMetrics.toolbarButtonHeight
            radius: DpMetrics.radiusMd
            color: saveMouse.containsMouse ? DpTheme.muted : DpTheme.card
            border.color: DpTheme.border
            border.width: DpMetrics.borderWidth
            Label {
                anchors.centerIn: parent
                text: qsTr("保存数据")
                color: DpTheme.text
                font.pixelSize: DpTypography.bodySmall
            }
            MouseArea {
                id: saveMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.toolTriggered("save")
            }
        }

        Rectangle {
            visible: root.showTrailingActions
            Layout.preferredWidth: DpMetrics.toolbarActionWidth
            Layout.preferredHeight: DpMetrics.toolbarButtonHeight
            radius: DpMetrics.radiusMd
            color: exportMouse.containsMouse ? DpTheme.primaryHover : DpTheme.primary
            Label {
                anchors.centerIn: parent
                text: qsTr("导出图形")
                color: DpTheme.white
                font.pixelSize: DpTypography.bodySmall
            }
            MouseArea {
                id: exportMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.toolTriggered("export")
            }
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
