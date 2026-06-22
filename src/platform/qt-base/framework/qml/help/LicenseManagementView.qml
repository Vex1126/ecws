import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

/**
 * 产品 License 管理（占位）：后续可对接 qt-license-client 或授权服务。
 */
Item {
    id: root
    anchors.fill: parent

    Rectangle {
        anchors.fill: parent
        color: Theme.surfaceColor

        ScrollView {
            anchors.fill: parent
            anchors.margins: Theme.spacingXL
            clip: true

            ColumnLayout {
                width: root.width - Theme.spacingXL * 2
                spacing: Theme.spacingL

                Label {
                    text: qsTr("License 管理")
                    font.pixelSize: Theme.fontSizeH2
                    font.bold: true
                    color: Theme.textPrimary
                    Layout.fillWidth: true
                }

                Label {
                    text: qsTr("此页面为占位：将展示产品授权状态、有效期、模块授权与激活入口。")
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
                    text: qsTr("当前状态")
                    font.pixelSize: Theme.fontSizeH3
                    font.bold: true
                    color: Theme.textPrimary
                    Layout.fillWidth: true
                }

                Label {
                    text: qsTr("未连接授权服务（演示）")
                    font.pixelSize: Theme.fontSizeBody
                    color: Theme.textPrimary
                    Layout.fillWidth: true
                }

                Item { Layout.fillHeight: true }
            }
        }
    }
}
