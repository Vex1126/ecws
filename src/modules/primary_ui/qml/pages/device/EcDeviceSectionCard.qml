import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

Rectangle {
    id: root
    color: "#FFFFFF"
    radius: 8
    border.width: 1
    border.color: Theme.borderColor

    property string title: ""
    property string iconName: "gear"
    property color iconColor: Theme.inesaPrimaryBlue
    property bool expanded: true
    default property alias contentData: contentColumn.data

    implicitHeight: headerRow.height + (expanded ? contentWrap.implicitHeight : 0)

    Column {
        anchors.fill: parent
        spacing: 0

        Item {
            id: headerRow
            width: parent.width
            height: 54

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 8

                SVG {
                    Layout.preferredWidth: 16
                    Layout.preferredHeight: 16
                    iconName: root.iconName
                    iconColor: root.iconColor
                    strokeWidth: 1.5
                }

                Label {
                    Layout.fillWidth: true
                    text: root.title
                    font.pixelSize: 16
                    font.weight: Font.Medium
                    color: Theme.textPrimary
                }

                SVG {
                    Layout.preferredWidth: 16
                    Layout.preferredHeight: 16
                    iconName: root.expanded ? "chevronUp" : "chevronDown"
                    iconColor: Theme.textSecondary
                    strokeWidth: 1.5
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.expanded = !root.expanded
            }
        }

        Item {
            id: contentWrap
            width: parent.width
            visible: root.expanded
            implicitHeight: contentColumn.implicitHeight + 16

            Column {
                id: contentColumn
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                anchors.topMargin: 0
                spacing: 0
            }
        }
    }
}
