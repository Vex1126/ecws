import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

/**
 * 折叠式「使用说明」页脚，参考 DearEIS getting_started + tooltips.node_help 的呈现方式：
 * 默认折叠为一个细条，点击标题展开正文（多段 qsTr 文案）。
 *
 * 用法：
 *   EisHowToUseFooter {
 *       Layout.fillWidth: true
 *       title: qsTr("如何使用：数据集")
 *       bullets: [ qsTr("..."), qsTr("...") ]
 *   }
 */
ColumnLayout {
    id: root

    property string title: qsTr("如何使用")
    /** 字符串数组，每项一段说明文字。 */
    property var bullets: []
    /** 默认折叠，点击标题后展开。 */
    property bool expanded: false

    spacing: 0
    Layout.fillWidth: true
    Layout.preferredHeight: expanded ? (headerRow.height + body.height + 16) : headerRow.height

    Rectangle {
        id: headerRow
        Layout.fillWidth: true
        Layout.preferredHeight: 32
        radius: 6
        color: "#F1F5F9"
        border.color: "#D5DEE8"
        border.width: 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 6

            Label {
                text: root.expanded ? "▾" : "▸"
                color: Theme.textSecondary
                font.pixelSize: 12
            }
            Label {
                Layout.fillWidth: true
                text: root.title
                color: Theme.textPrimary
                font.pixelSize: 12
                font.weight: Font.Medium
            }
            Label {
                text: root.expanded ? qsTr("收起") : qsTr("展开")
                color: Theme.inesaPrimaryBlue || "#2563EB"
                font.pixelSize: 11
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.expanded = !root.expanded
        }
    }

    Rectangle {
        id: body
        Layout.fillWidth: true
        visible: root.expanded
        implicitHeight: bodyCol.implicitHeight + 16
        radius: 6
        color: "#FAFBFD"
        border.color: "#E2E8F0"
        border.width: 1

        ColumnLayout {
            id: bodyCol
            anchors.fill: parent
            anchors.margins: 10
            spacing: 6

            Repeater {
                model: root.bullets
                delegate: RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Label {
                        Layout.preferredWidth: 8
                        text: "•"
                        color: Theme.inesaPrimaryBlue || "#2563EB"
                        font.pixelSize: 12
                    }
                    Label {
                        Layout.fillWidth: true
                        text: modelData
                        color: Theme.textSecondary
                        font.pixelSize: 11
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }
}
