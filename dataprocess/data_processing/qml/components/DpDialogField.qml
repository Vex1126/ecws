import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.DataProcessing 1.0

ColumnLayout {
    id: root
    property string label: ""
    default property alias content: fieldHost.data
    spacing: DpMetrics.spacingXs

    Label {
        text: root.label
        color: DpTheme.textMuted
        font.pixelSize: DpTypography.body
    }

    Item {
        id: fieldHost
        Layout.fillWidth: true
        implicitHeight: children.length > 0 ? children[0].implicitHeight : 0
        onChildrenChanged: {
            if (children.length > 0) {
                children[0].anchors.left = fieldHost.left
                children[0].anchors.right = fieldHost.right
            }
        }
    }
}
