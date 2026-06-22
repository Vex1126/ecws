import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: root

    signal backRequested()

    color: DpTheme.card
    implicitHeight: DpMetrics.pageHeaderHeight

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: DpMetrics.pageMargin
        anchors.rightMargin: DpMetrics.pageMargin
        spacing: DpMetrics.spacingHeader

        Item {
            Layout.preferredWidth: DpMetrics.pageHeaderBackWidth
            Layout.preferredHeight: DpMetrics.pageHeaderBackHeight

            Label {
                anchors.centerIn: parent
                text: "‹"
                color: DpTheme.textStrong
                font.pixelSize: DpTypography.headerIcon
                font.weight: Font.Light
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.backRequested()
            }
        }

        Item {
            Layout.preferredWidth: DpMetrics.pageHeaderIconSize
            Layout.preferredHeight: DpMetrics.pageHeaderIconSize

            Rectangle { x: 2; y: 14; width: 3; height: 8; radius: 1.5; color: DpTheme.dataAccent }
            Rectangle { x: 10; y: 8; width: 3; height: 14; radius: 1.5; color: DpTheme.dataAccent }
            Rectangle { x: 18; y: 4; width: 3; height: 18; radius: 1.5; color: DpTheme.dataAccent }
            Rectangle { x: 1; y: 22; width: 22; height: DpMetrics.indicatorSize; radius: 1; color: DpTheme.dataAccent }
        }

        Label {
            text: qsTr("数据处理")
            color: DpTheme.textStrong
            font.pixelSize: DpTypography.pageTitle
            font.weight: Font.Medium
        }

        Label {
            text: qsTr("· 解析、绘图与离线分析")
            color: DpTheme.textSubtle
            font.pixelSize: DpTypography.pageSubtitle
        }

        Item {
            Layout.fillWidth: true
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: DpMetrics.dividerSize
        color: DpTheme.border
    }
}
