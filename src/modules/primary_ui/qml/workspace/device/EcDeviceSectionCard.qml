import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.PrimaryUI 1.0

/// 可折叠设备详情卡片 — 对齐 DeviceManagement.tsx：p-5 标题区、px-5 pb-5 内容区、shadow-sm
Rectangle {
    id: root

    color: "#FFFFFF"
    radius: 8
    border.width: 1
    border.color: "#E2E8F0"

    property string title: ""
    property string iconName: "gear"
    property color iconColor: Theme.inesaPrimaryBlue
    property bool expanded: true
    property bool showReadonlyBadge: false

    readonly property int sectionPadding: 20
    readonly property int titleFontSize: 16
    readonly property int chevronSize: 20
    readonly property color mutedForeground: "#64748B"

    default property alias contentData: contentColumn.data

    implicitHeight: headerRow.implicitHeight + (expanded ? contentWrap.implicitHeight : 0)

    // shadow-sm: 0 1px 2px rgb(0 0 0 / 5%)
    Rectangle {
        z: -1
        anchors.fill: parent
        anchors.topMargin: 1
        anchors.bottomMargin: -1
        radius: root.radius
        color: "#000000"
        opacity: 0.04
    }

    Column {
        anchors.fill: parent
        spacing: 0

        Item {
            id: headerRow
            width: parent.width
            implicitHeight: headerLayout.implicitHeight + root.sectionPadding * 2

            RowLayout {
                id: headerLayout
                anchors.fill: parent
                anchors.leftMargin: root.sectionPadding
                anchors.rightMargin: root.sectionPadding
                anchors.topMargin: root.sectionPadding
                anchors.bottomMargin: root.sectionPadding
                spacing: 8

                SVG {
                    Layout.preferredWidth: 16
                    Layout.preferredHeight: 16
                    iconName: root.iconName
                    iconColor: root.iconColor
                    strokeWidth: 1.5
                }

                Label {
                    text: root.title
                    font.pixelSize: root.titleFontSize
                    font.weight: Font.Medium
                    color: Theme.textPrimary
                }

                RowLayout {
                    visible: root.showReadonlyBadge
                    spacing: 4
                    SVG {
                        Layout.preferredWidth: 14
                        Layout.preferredHeight: 14
                        iconName: "lock"
                        iconColor: root.mutedForeground
                        strokeWidth: 1.5
                    }
                    Label {
                        text: qsTr("只读")
                        font.pixelSize: 12
                        color: root.mutedForeground
                    }
                }

                Item { Layout.fillWidth: true }

                SVG {
                    Layout.preferredWidth: root.chevronSize
                    Layout.preferredHeight: root.chevronSize
                    iconName: root.expanded ? "chevronUp" : "chevronDown"
                    iconColor: root.mutedForeground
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
            implicitHeight: contentColumn.implicitHeight + root.sectionPadding

            Column {
                id: contentColumn
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.leftMargin: root.sectionPadding
                anchors.rightMargin: root.sectionPadding
                anchors.bottomMargin: root.sectionPadding
                spacing: 0
            }
        }
    }
}
