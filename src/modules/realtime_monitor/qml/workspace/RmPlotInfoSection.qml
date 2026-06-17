import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.RealtimeMonitor 1.0

ColumnLayout {
    id: root
    Layout.fillWidth: true
    spacing: 0

    property string title: ""
    property string iconName: "info"

    default property alias content: bodyColumn.data

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 36
        color: RmDialogTheme.sectionBg

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 6

            SVG {
                width: 14
                height: 14
                iconName: root.iconName
                iconColor: RmDialogTheme.mutedColor
            }
            Label {
                Layout.fillWidth: true
                text: root.title
                font.pixelSize: 12
                font.weight: Font.Medium
                color: RmDialogTheme.fgColor
            }
        }
    }

    ColumnLayout {
        id: bodyColumn
        Layout.fillWidth: true
        spacing: 0
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 1
        color: RmDialogTheme.borderColor
    }
}
