import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

Item {
    id: root
    anchors.fill: parent

    Rectangle {
        anchors.fill: parent
        color: Theme.surfaceColor

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.spacingXL
            spacing: Theme.spacingL

            Label {
                text: qsTr("进程管理")
                font.pixelSize: Theme.fontSizeH2
                font.bold: true
                color: Theme.textPrimary
                Layout.fillWidth: true
            }

            Label {
                text: qsTr("此页面用于统一展示关键进程状态、启动参数与基础启停控制。")
                font.pixelSize: Theme.fontSizeBody
                color: Theme.textSecondary
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Theme.dividerColor
            }

            Label {
                text: qsTr("当前版本为占位页面，后续可接入进程监控与运维能力。")
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.textSecondary
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Item { Layout.fillHeight: true }
        }
    }
}
