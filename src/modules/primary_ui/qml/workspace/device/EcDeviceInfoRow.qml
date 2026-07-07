import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.PrimaryUI 1.0

/// 设备详情键值行 — 对齐 DeviceManagement.tsx
/// 标签：14px Regular、#64748B；值：14px Medium、Theme.textPrimary（可选 valueColor / valueMono）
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
            font.weight: Font.Normal
            color: root.mutedForeground
        }

        Item { Layout.fillWidth: true }

        Label {
            text: root.value
            font.pixelSize: root.rowFontSize
            font.weight: Font.Medium
            // font.family: root.valueMono ? "Consolas" : ""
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
