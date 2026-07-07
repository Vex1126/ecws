import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.DataProcessing 1.0

Item {
    id: root
    property string title: ""
    property color iconColor: DpTheme.primary
    default property alias content: contentArea.data
    readonly property int headerHeight: DpMetrics.tableHeaderHeight

    implicitWidth: DpMetrics.sidebarWidth
    implicitHeight: headerHeight + 180

    Column {
        anchors.fill: parent
        spacing: DpMetrics.spacingNone
        Rectangle {
            width: parent.width - parent.spacing
            height: headerHeight
            color: headerMa.containsMouse ? DpTheme.muted : DpTheme.rowDivider
            border.color: DpTheme.border
            border.width: DpMetrics.borderWidth
            MouseArea { id: headerMa; anchors.fill: parent; hoverEnabled: true }
            RowLayout {
                anchors.fill: parent
                anchors.margins: DpMetrics.spacingXs
                spacing: DpMetrics.spacingSm
                Rectangle { width: 18; height: 18; color: iconColor; radius: DpMetrics.radiusXs; Layout.alignment: Qt.AlignVCenter }
                Label { text: root.title; font.pixelSize: DpTypography.panelTitle; color: DpTheme.text; Layout.alignment: Qt.AlignVCenter }
                Item { Layout.fillWidth: true }
            }
        }
        Item { id: contentArea; width: parent.width - parent.spacing; height: Math.max(60, parent.height - headerHeight) }
    }
    Rectangle { anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.right: parent.right; width: DpMetrics.dividerSize; color: DpTheme.border }
    Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: DpMetrics.dividerSize; color: DpTheme.border }
}
