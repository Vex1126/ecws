import QtQuick
import QtQuick.Controls
import qtbase

Item {
    id: root

    property var tabs: []
    /** When non-empty, per-tab enabled flags (missing entries default to true). */
    property var tabEnabled: []
    property int currentIndex: 0

    property color activeTextColor: Theme.inesaPrimaryBlue
    property color inactiveTextColor: Theme.textSecondary
    property color indicatorColor: activeTextColor

    property int labelFontPixelSize: 13
    property int tabMinWidth: 96
    property int tabHorizontalPadding: 20
    property int tabSpacing: 24
    property int leftMargin: 0
    property int barHeight: 44

    property int indicatorHeight: 4
    property int indicatorRadius: 2
    property int indicatorMinWidth: 48
    property int indicatorMaxWidth: 124

    signal tabClicked(int index)

    function isTabEnabled(index) {
        if (root.tabEnabled.length === 0)
            return true
        if (index < 0 || index >= root.tabEnabled.length)
            return true
        return !!root.tabEnabled[index]
    }

    implicitHeight: barHeight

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
                readonly property bool enabled: root.isTabEnabled(index)
                width: Math.max(root.tabMinWidth, tabLabel.implicitWidth + root.tabHorizontalPadding)
                height: root.barHeight

                Label {
                    id: tabLabel
                    anchors.top: parent.top
                    anchors.topMargin: 4
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: modelData
                    opacity: enabled ? 1.0 : 0.45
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
                    enabled: enabled
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: root.tabClicked(index)
                }
            }
        }
    }
}
