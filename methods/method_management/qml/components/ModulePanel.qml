import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root
    property string title: ""
    property color iconColor: "#2a7fd4"
    default property alias content: contentArea.data
    readonly property int headerHeight: 32

    implicitWidth: 280
    implicitHeight: headerHeight + 180

    Column {
        anchors.fill: parent
        spacing: 0

        Rectangle {
            width: parent.width - parent.spacing
            height: headerHeight
            color: headerMa.containsMouse ? "#e6e6e6" : "#eee"
            border.color: "#ddd"
            border.width: 1

            MouseArea {
                id: headerMa
                anchors.fill: parent
                hoverEnabled: true
            }

            RowLayout {
                anchors.fill: parent
                anchors.margins: 6
                spacing: 8

                Rectangle {
                    width: 18
                    height: 18
                    color: iconColor
                    radius: 2
                    Layout.alignment: Qt.AlignVCenter
                }
                Label {
                    text: root.title
                    font.pixelSize: 13
                    color: "#333"
                    Layout.alignment: Qt.AlignVCenter
                }
                Item { Layout.fillWidth: true }
            }
        }

        Item {
            id: contentArea
            width: parent.width - parent.spacing
            height: Math.max(60, parent.height - headerHeight)
        }
    }

    Rectangle {
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        width: 1
        color: "#ddd"
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: "#ddd"
    }
}

