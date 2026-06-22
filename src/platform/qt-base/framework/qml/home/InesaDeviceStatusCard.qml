import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

/**
 * 单台设备：名称、型号、SN、Ready 灯、三项关键属性、详情入口。
 * readyState: "ready" | "warning" | "error" | "offline"
 */
Rectangle {
    id: root
    color: Theme.inesaPanelSurface
    radius: Theme.radiusMedium
    border.width: 1
    border.color: Theme.borderColor
    implicitHeight: contentCol.implicitHeight + 2 * Theme.spacingXS

    property string deviceName: "INESA MS System"
    property string modelName: "Model"
    property string serialNo: "SN--------"
    /// "ready" | "warning" | "error" | "offline"
    property string readyState: "ready"

    /// 子面板内展示的三项关键属性（由父组件注入业务含义）
    property string attr1Label: qsTr("通讯")
    property string attr1Value: "—"
    property string attr2Label: qsTr("状态")
    property string attr2Value: "—"
    property string attr3Label: qsTr("备注")
    property string attr3Value: "—"

    signal detailClicked()

    function readyColor() {
        switch (readyState) {
        case "ready":
            return Theme.successColor
        case "warning":
            return Theme.warningColor
        case "error":
            return Theme.errorColor
        default:
            return Theme.textDisabled
        }
    }

    function readyLabel() {
        switch (readyState) {
        case "ready":
            return "Ready"
        case "warning":
            return "Warn"
        case "error":
            return "Fault"
        default:
            return "Off"
        }
    }

    ColumnLayout {
        id: contentCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Theme.spacingXS
        spacing: 2

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingXS

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                Label {
                    text: root.deviceName
                    font.pixelSize: Theme.fontSizeBody
                    font.bold: true
                    color: Theme.textPrimary
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Label {
                    text: root.modelName + " · " + root.serialNo
                    font.pixelSize: Theme.fontSizeHint
                    color: Theme.textSecondary
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }

            Item {
                Layout.alignment: Qt.AlignTop | Qt.AlignRight
                /// 宽度不用 detailBtn.implicitWidth，避免与外层 Item / Button 形成绑定环
                readonly property int _detailBtnImplicitWidth: Math.max(28, detailTextMetrics.width + 2 * Theme.spacingXS)
                implicitWidth: Math.max(statusRow.implicitWidth, _detailBtnImplicitWidth)
                implicitHeight: statusRow.implicitHeight + 2 + 20

                TextMetrics {
                    id: detailTextMetrics
                    text: "..."
                    font.pixelSize: Theme.fontSizeStatus
                    font.bold: true
                }

                Row {
                    id: statusRow
                    anchors.right: parent.right
                    anchors.top: parent.top
                    spacing: 3
                    Rectangle {
                        width: 6
                        height: 6
                        radius: 3
                        color: root.readyColor()
                        border.width: 1
                        border.color: "#ffffff"
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Label {
                        text: root.readyLabel()
                        font.pixelSize: Theme.fontSizeCaption
                        color: root.readyColor()
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                /// 不用 Controls.Button：自定义 contentItem 易与 implicitWidth 形成绑定环（Qt 日志报 Button implicitWidth）
                Item {
                    id: detailHit
                    readonly property int detailWidth: Math.max(28, detailTextMetrics.width + 2 * Theme.spacingXS)
                    width: detailWidth
                    implicitWidth: detailWidth
                    implicitHeight: 20
                    anchors.right: parent.right
                    anchors.top: statusRow.bottom
                    anchors.topMargin: 2

                    MouseArea {
                        id: detailMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.detailClicked()
                    }
                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.radiusSmall
                        color: detailMa.pressed ? "#1a5a97"
                               : (detailMa.containsMouse ? "#2E7EC4" : Theme.inesaPrimaryBlue)
                    }
                    Label {
                        anchors.centerIn: parent
                        text: "..."
                        font.pixelSize: Theme.fontSizeStatus
                        font.bold: true
                        color: "#ffffff"
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.topMargin: 0
            spacing: 0

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingXS
                Label {
                    text: root.attr1Label
                    font.pixelSize: Theme.fontSizeStatus
                    color: Theme.textSecondary
                }
                Item { Layout.fillWidth: true }
                Label {
                    text: root.attr1Value
                    font.pixelSize: Theme.fontSizeStatus
                    color: Theme.textPrimary
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideRight
                    Layout.maximumWidth: 140
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingXS
                Label {
                    text: root.attr2Label
                    font.pixelSize: Theme.fontSizeStatus
                    color: Theme.textSecondary
                }
                Item { Layout.fillWidth: true }
                Label {
                    text: root.attr2Value
                    font.pixelSize: Theme.fontSizeStatus
                    color: Theme.textPrimary
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideRight
                    Layout.maximumWidth: 140
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingXS
                Label {
                    text: root.attr3Label
                    font.pixelSize: Theme.fontSizeStatus
                    color: Theme.textSecondary
                }
                Item { Layout.fillWidth: true }
                Label {
                    text: root.attr3Value
                    font.pixelSize: Theme.fontSizeStatus
                    color: Theme.textPrimary
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideRight
                    Layout.maximumWidth: 140
                }
            }
        }
    }
}
