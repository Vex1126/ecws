import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

/**
 * TipsDialog 可视壳层 — 对齐 doc/tips_dialog_panel.qml（白卡 + 标题 + 状态图标 + 消息 + 按钮）。
 * 不含 Popup 模态/遮罩，由 MlTipsDialog 作为外层宿主。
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

    signal closeClicked()
    signal cancelClicked()
    signal confirmClicked()

    readonly property int statusIconSize: 48
    readonly property int statusIconBlockWidth: type === "" ? 0 : (statusIconSize + 12)
    readonly property real textColumnWidth: Math.max(160, layoutDialogWidth - 48 - statusIconBlockWidth)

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
                font.weight: Font.Medium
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
            Layout.preferredHeight: bodyHost.bodyContentHeight
            Layout.minimumHeight: 56

            readonly property real bodyContentHeight: {
                var h = root.textBlockHeight(messageText)
                if (detailTextBlock.visible)
                    h += 8 + root.textBlockHeight(detailTextBlock)
                return Math.max(56, h + 4)
            }

            Row {
                width: parent.width
                spacing: root.type === "" ? 0 : 12

                Rectangle {
                    width: root.type === "" ? 0 : root.statusIconSize
                    height: root.type === "" ? 0 : root.statusIconSize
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

                Column {
                    width: root.textColumnWidth
                    spacing: 8

                    Text {
                        id: messageText
                        width: root.textColumnWidth
                        text: root.message
                        font.pixelSize: 14
                        color: "#1D2129"
                        wrapMode: Text.WordWrap
                        horizontalAlignment: root.type === "" ? Text.AlignHCenter : Text.AlignLeft
                    }

                    Text {
                        id: detailTextBlock
                        width: root.textColumnWidth
                        visible: root.detailText.length > 0
                        text: root.detailTextForDisplay
                        font.pixelSize: 13
                        color: "#86909C"
                        wrapMode: Text.WrapAnywhere
                        horizontalAlignment: root.type === "" ? Text.AlignHCenter : Text.AlignLeft
                    }
                }
            }
        }

        RowLayout {
            visible: root.showCancel || root.showConfirmButton
            Layout.fillWidth: true
            Layout.leftMargin: 20
            Layout.rightMargin: 20
            Layout.bottomMargin: 20
            spacing: 8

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

            Item { Layout.fillWidth: true }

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
