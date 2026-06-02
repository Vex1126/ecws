import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

/// 设备详情键值行 — 对齐 DeviceManagement.tsx：14px、py-2、底部分割线
Item {
    id: root

    property string label: ""
    property string value: ""
    property color valueColor: Theme.textPrimary
    property bool valueMono: false
    property bool showBottomBorder: true

    readonly property int rowFontSize: 14
    readonly property int rowVPad: 8
    readonly property color mutedForeground: "#64748B"
    readonly property color rowBorder: "#E2E8F0"

    implicitWidth: parent ? parent.width : 0
    implicitHeight: rowLayout.height + (showBottomBorder ? 1 : 0)

    RowLayout {
        id: rowLayout
        width: parent.width
        height: root.rowVPad * 2 + root.rowFontSize
        spacing: 8

        Label {
            text: root.label
            font.pixelSize: root.rowFontSize
            color: root.mutedForeground
        }

        Item { Layout.fillWidth: true }

        Label {
            text: root.value
            font.pixelSize: root.rowFontSize
            font.weight: Font.Medium
            font.family: root.valueMono ? "Consolas" : undefined
            color: root.valueColor
            horizontalAlignment: Text.AlignRight
        }
    }

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        visible: root.showBottomBorder
        color: root.rowBorder
    }
}
