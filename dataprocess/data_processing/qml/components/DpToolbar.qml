import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Ms.DataProcessing 1.0

Rectangle {
    id: root
    color: DpTheme.card
    border.color: DpTheme.border
    border.width: 0
    implicitHeight: 45

    signal toolTriggered(string toolId)
    property string label: ""
    property var tools: []
    property var activeTools: ({})
    property bool showTrailingActions: false

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 6

        Label {
            text: root.label
            color: DpTheme.textMuted
            font.pixelSize: 11
        }

        Repeater {
            model: root.tools

            delegate: Rectangle {
                required property var modelData
                Layout.preferredHeight: 28
                Layout.preferredWidth: toolText.implicitWidth + 24
                radius: 6
                color: root.activeTools[modelData.id] ? "#F0F6FF"
                      : (toolMouse.containsMouse ? DpTheme.muted : DpTheme.card)
                border.width: 1
                border.color: root.activeTools[modelData.id] ? DpTheme.primary : DpTheme.border

                Label {
                    id: toolText
                    anchors.centerIn: parent
                    text: modelData.label
                    color: root.activeTools[modelData.id] ? DpTheme.primary : DpTheme.text
                    font.pixelSize: 11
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
            Layout.preferredWidth: 78
            Layout.preferredHeight: 28
            radius: 6
            color: saveMouse.containsMouse ? DpTheme.muted : DpTheme.card
            border.color: DpTheme.border
            border.width: 1
            Label {
                anchors.centerIn: parent
                text: qsTr("保存数据")
                color: DpTheme.text
                font.pixelSize: 11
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
            Layout.preferredWidth: 78
            Layout.preferredHeight: 28
            radius: 6
            color: exportMouse.containsMouse ? DpTheme.primaryHover : DpTheme.primary
            Label {
                anchors.centerIn: parent
                text: qsTr("导出图形")
                color: "white"
                font.pixelSize: 11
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
        height: 1
        color: DpTheme.border
    }
}
