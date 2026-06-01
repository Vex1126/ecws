import QtQuick
import QtQuick.Controls
import qtbase

Item {
    id: root

    property var tabs: []
    property int currentIndex: 0

    property color activeTextColor: Theme.inesaPrimaryBlue
    property color inactiveTextColor: Theme.textSecondary
    property color indicatorColor: activeTextColor

    property int labelFontPixelSize: 13
    property int tabMinWidth: 96
    property int tabHorizontalPadding: 20
    property int tabSpacing: 24
    property int leftMargin: 0

    property int indicatorHeight: 4
    property int indicatorRadius: 2
    property int indicatorMinWidth: 48
    property int indicatorMaxWidth: 124

    signal tabClicked(int index)

    implicitHeight: 44

    Row {
        anchors.left: parent.left
        anchors.leftMargin: root.leftMargin
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.tabSpacing

        Repeater {
            model: root.tabs

            delegate: Item {
                required property int index
                required property string modelData
                width: Math.max(root.tabMinWidth, tabLabel.implicitWidth + root.tabHorizontalPadding)
                height: root.height

                Label {
                    id: tabLabel
                    anchors.top: parent.top
                    anchors.topMargin: 4
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: modelData
                    color: index === root.currentIndex ? root.activeTextColor : root.inactiveTextColor
                    font.pixelSize: root.labelFontPixelSize
                    font.weight: index === root.currentIndex ? Font.Medium : Font.Normal
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(Math.max(tabLabel.implicitWidth + 12, root.indicatorMinWidth), root.indicatorMaxWidth)
                    height: root.indicatorHeight
                    radius: root.indicatorRadius
                    color: root.indicatorColor
                    visible: index === root.currentIndex
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.tabClicked(index)
                }
            }
        }
    }
}
