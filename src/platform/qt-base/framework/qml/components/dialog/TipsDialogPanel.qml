import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

/**
 * 提示弹框可视壳层 — 白卡 + 标题 + 状态图标 + 消息 + 按钮。
 * 不含 Popup 模态/遮罩，由 TipsDialog 作为外层宿主。
 */
Item {
    id: root

    implicitWidth: dialogWidth
    implicitHeight: layout.implicitHeight > 0 ? layout.implicitHeight : 220

    property int dialogWidth: 480
    /** 由外层 Popup.width 注入 */
    property int layoutDialogWidth: dialogWidth
    width: layoutDialogWidth

    property string title: qsTr("提醒")
    /** error / warning / info / success / 空字符串隐藏图标 */
    property string type: ""
    property string message: ""
    property string detailText: ""
    property bool showCancel: false
    property string confirmText: qsTr("确定")
    property string cancelText: qsTr("取消")
    property bool showTitleBar: true
    property bool showConfirmButton: true
    property bool showFooterCheckbox: false
    property string footerCheckboxText: ""
    property bool footerCheckboxChecked: false

    signal closeClicked()
    signal cancelClicked()
    signal confirmClicked()
    signal footerCheckboxToggled(bool checked)

    readonly property int statusIconSize: 48
    readonly property int iconTextGap: 24
    readonly property real bodyContentWidth: layoutDialogWidth - 40
    readonly property int statusIconBlockWidth: type === "" ? 0 : (statusIconSize + iconTextGap)
    readonly property real textAreaMaxWidth: Math.max(120, bodyContentWidth - statusIconBlockWidth)

    readonly property var statusStyle: {
        switch (type) {
        case "error":
            return { bg: "#FEE2E2", fg: "#EF4444", icon: "alert" }
        case "warning":
            return { bg: "#FFEDD5", fg: "#F59E0B", icon: "alert" }
        case "info":
            return { bg: "#DBEAFE", fg: Theme.inesaPrimaryBlue, icon: "activity" }
        case "success":
            return { bg: "#DCFCE7", fg: "#22C55E", icon: "checkCircle" }
        default:
            return { bg: "transparent", fg: Theme.textPrimary, icon: "" }
        }
    }

    readonly property string detailTextForDisplay: {
        if (!detailText || detailText.length === 0)
            return ""
        return String(detailText).replace(/\//g, "/\u200B")
    }

    function textBlockHeight(textItem) {
        if (!textItem || !textItem.visible || textItem.text.length === 0)
            return 0
        var linePx = textItem.font.pixelSize * 1.35
        var fromLines = textItem.lineCount > 0 ? Math.ceil(textItem.lineCount * linePx) : 0
        var fromContent = textItem.contentHeight > 0 ? Math.ceil(textItem.contentHeight) : 0
        return Math.max(fromContent, fromLines)
    }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: 8
        color: "#FFFFFF"
        border.width: 1
        border.color: "#E8E8E8"
    }

    Rectangle {
        z: -1
        anchors.fill: card
        anchors.topMargin: 2
        anchors.bottomMargin: -2
        radius: card.radius
        color: "#000000"
        opacity: 0.04
    }

    ColumnLayout {
        id: layout
        anchors.fill: parent
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 20
            Layout.rightMargin: 20
            Layout.topMargin: 16
            spacing: 8

            Label {
                visible: root.showTitleBar
                Layout.fillWidth: root.showTitleBar
                text: root.title
                font.pixelSize: 16
                font.weight: Font.Bold
                color: "#1D2129"
                elide: Text.ElideRight
            }

            Item {
                Layout.fillWidth: true
                visible: !root.showTitleBar
            }

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                width: 28
                height: 28
                radius: 14
                color: closeMouse.containsMouse ? "#E8E8E8" : "#F5F5F5"

                SVG {
                    anchors.centerIn: parent
                    width: 14
                    height: 14
                    iconName: "close"
                    iconColor: "#86909C"
                    strokeWidth: 1.5
                }

                MouseArea {
                    id: closeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.closeClicked()
                }
            }
        }

        Item {
            id: bodyHost
            Layout.fillWidth: true
            Layout.leftMargin: 20
            Layout.rightMargin: 20
            Layout.topMargin: 16
            Layout.bottomMargin: 16
            Layout.preferredHeight: Math.max(56, bodyRow.implicitHeight)
            Layout.minimumHeight: 56

            TextMetrics {
                id: messageLineMetrics
                font.pixelSize: 14
                text: root.message
            }

            readonly property bool contentSingleLine: {
                if (root.type === "")
                    return true
                if (root.detailText.length > 0)
                    return false
                var iconPart = root.type !== "" ? root.statusIconSize + root.iconTextGap : 0
                return (iconPart + messageLineMetrics.width) <= root.bodyContentWidth
            }

            TextMetrics {
                id: detailLineMetrics
                font.pixelSize: 13
                text: root.detailTextForDisplay
            }

            RowLayout {
                id: bodyRow
                spacing: root.type === "" ? 0 : root.iconTextGap
                anchors.verticalCenter: parent.verticalCenter
                anchors.horizontalCenter: bodyHost.contentSingleLine ? parent.horizontalCenter : undefined
                anchors.left: bodyHost.contentSingleLine ? undefined : parent.left
                anchors.right: bodyHost.contentSingleLine ? undefined : parent.right
                width: bodyHost.contentSingleLine ? implicitWidth : parent.width

                Rectangle {
                    Layout.preferredWidth: root.type === "" ? 0 : root.statusIconSize
                    Layout.preferredHeight: root.type === "" ? 0 : root.statusIconSize
                    Layout.alignment: Qt.AlignVCenter
                    radius: 8
                    visible: root.type !== ""
                    color: root.statusStyle.bg

                    SVG {
                        anchors.centerIn: parent
                        width: 24
                        height: 24
                        iconName: root.statusStyle.icon
                        iconColor: root.statusStyle.fg
                        strokeWidth: 1.5
                    }
                }

                ColumnLayout {
                    spacing: 8
                    Layout.alignment: Qt.AlignVCenter
                    Layout.preferredWidth: bodyHost.contentSingleLine
                            ? Math.max(messageLineMetrics.width, detailTextBlock.visible ? detailLineMetrics.width : 0)
                            : root.textAreaMaxWidth

                    Text {
                        id: messageText
                        width: bodyHost.contentSingleLine ? messageLineMetrics.width : root.textAreaMaxWidth
                        Layout.preferredWidth: width
                        text: root.message
                        font.pixelSize: 14
                        color: "#1D2129"
                        wrapMode: bodyHost.contentSingleLine ? Text.NoWrap : Text.WordWrap
                        horizontalAlignment: Text.AlignHCenter
                    }

                    Text {
                        id: detailTextBlock
                        width: bodyHost.contentSingleLine ? detailLineMetrics.width : root.textAreaMaxWidth
                        Layout.preferredWidth: width
                        visible: root.detailText.length > 0
                        text: root.detailTextForDisplay
                        font.pixelSize: 13
                        color: "#86909C"
                        wrapMode: bodyHost.contentSingleLine ? Text.NoWrap : Text.WrapAnywhere
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }
        }

        RowLayout {
            visible: root.showFooterCheckbox || root.showCancel || root.showConfirmButton
            Layout.fillWidth: true
            Layout.leftMargin: 20
            Layout.rightMargin: 20
            Layout.bottomMargin: 20
            spacing: 8

            CheckBox {
                visible: root.showFooterCheckbox
                Layout.alignment: Qt.AlignVCenter
                text: root.footerCheckboxText
                checked: root.footerCheckboxChecked
                font.pixelSize: 14
                indicator.width: 16
                indicator.height: 16
                onToggled: function(checked) {
                    root.footerCheckboxChecked = checked
                    root.footerCheckboxToggled(checked)
                }
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                visible: root.showCancel
                Layout.preferredWidth: 80
                Layout.preferredHeight: 36
                radius: 8
                color: cancelMouse.containsMouse ? "#F5F5F5" : "#FFFFFF"
                border.width: 1
                border.color: "#E8E8E8"

                Label {
                    anchors.centerIn: parent
                    text: root.cancelText
                    font.pixelSize: 14
                    color: "#1D2129"
                }

                MouseArea {
                    id: cancelMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.cancelClicked()
                }
            }

            Rectangle {
                visible: root.showConfirmButton
                Layout.preferredWidth: 80
                Layout.preferredHeight: 36
                radius: 8
                color: confirmMouse.containsMouse ? "#1A5A93" : Theme.inesaPrimaryBlue

                Label {
                    anchors.centerIn: parent
                    text: root.confirmText
                    font.pixelSize: 14
                    color: "#FFFFFF"
                }

                MouseArea {
                    id: confirmMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.confirmClicked()
                }
            }
        }
    }
}
