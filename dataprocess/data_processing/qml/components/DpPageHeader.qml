import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: root

    signal backRequested()

    color: DpTheme.card
    implicitHeight: 72

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 24
        anchors.rightMargin: 24
        spacing: 18

        Item {
            Layout.preferredWidth: 26
            Layout.preferredHeight: 40

            Label {
                anchors.centerIn: parent
                text: "‹"
                color: "#111827"
                font.pixelSize: 34
                font.weight: Font.Light
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.backRequested()
            }
        }

        Item {
            Layout.preferredWidth: 24
            Layout.preferredHeight: 24

            Rectangle { x: 2; y: 14; width: 3; height: 8; radius: 1.5; color: "#36CFC9" }
            Rectangle { x: 10; y: 8; width: 3; height: 14; radius: 1.5; color: "#36CFC9" }
            Rectangle { x: 18; y: 4; width: 3; height: 18; radius: 1.5; color: "#36CFC9" }
            Rectangle { x: 1; y: 22; width: 22; height: 2; radius: 1; color: "#36CFC9" }
        }

        Label {
            text: qsTr("数据处理")
            color: "#111827"
            font.pixelSize: 22
            font.weight: Font.Medium
        }

        Label {
            text: qsTr("· 解析、绘图与离线分析")
            color: "#8B95A5"
            font.pixelSize: 16
        }

        Item {
            Layout.fillWidth: true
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
