import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

/**
 * 右上角通知：下拉与设计稿一致——标题区「通知」+「N 条未读」；条目图标圆形底、未读浅蓝底、底部「全部标记为已读」。
 */
Row {
    id: root
    spacing: Theme.spacingS

    property color chromeForeground: Theme.textPrimary
    property bool showDeviceReadyRow: true

    signal markAllReadRequested()
    signal notificationSelected(int index, var entry)

    readonly property int unreadCount: {
        var n = 0
        for (var i = 0; i < notifModel.count; ++i) {
            if (!notifModel.get(i).read)
                n++
        }
        return n
    }

    ListModel {
        id: notifModel
        ListElement {
            kind: "success"
            read: 0
            time: "5分钟前"
            title: "设备连接成功"
            detail: "INESA MS System 已成功连接"
        }
        ListElement {
            kind: "info"
            read: 1
            time: "10分钟前"
            title: "数据采集完成"
            detail: "样品 Sample_001 采集已完成"
        }
        ListElement {
            kind: "warning"
            read: 1
            time: "1小时前"
            title: "真空度偏低"
            detail: "当前真空度 6.2e-5 Torr，建议检查"
        }
    }

    Item {
        width: bellButton.width
        height: bellButton.height

        FigmaButton {
            id: bellButton
            flat: true
            display: AbstractButton.IconOnly
            padding: 4
            onClicked: notifPopup.open()

            contentItem: Item {
                width: 26
                height: 26
                SVG {
                    anchors.centerIn: parent
                    width: 20
                    height: 20
                    iconName: "bell"
                    iconColor: root.chromeForeground
                }
            }
        }

        Item {
            visible: root.unreadCount > 0
            x: bellButton.width - 6
            y: -3
            width: badgeTxt.implicitWidth + 8
            height: 18
            z: 1
            Rectangle {
                anchors.fill: parent
                radius: height * 0.5
                color: Theme.errorColor
                border.width: 1
                border.color: "#ffffff"
            }
            Label {
                id: badgeTxt
                anchors.centerIn: parent
                text: root.unreadCount > 99 ? "99+" : String(root.unreadCount)
                font.pixelSize: Theme.fontSizeCaption
                font.bold: true
                color: "#ffffff"
            }
        }
    }

    Row {
        id: deviceReadyRow
        visible: showDeviceReadyRow
        spacing: 6
        Rectangle {
            width: 8
            height: 8
            radius: 4
            color: Theme.successColor
            border.width: 1
            border.color: "#ffffff"
            anchors.verticalCenter: parent.verticalCenter
        }
        Label {
            text: qsTr("设备就绪")
            font.pixelSize: Theme.fontSizeSmall
            color: root.chromeForeground
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Popup {
        id: notifPopup
        padding: 0
        width: Math.min(420, 400)
        height: Math.min(420, 520)
        parent: Overlay.overlay
        x: 0
        y: 0
        dim: true
        modal: false
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        onOpened: {
            var w = notifPopup.parent
            if (!w)
                return
            var g = root.mapToItem(w, root.width, 0)
            notifPopup.x = Math.max(8, g.x - notifPopup.width + 40)
            notifPopup.y = Math.max(8, g.y + Theme.topNavBarHeight * 0.5)
        }

        background: Rectangle {
            color: Theme.surfaceColor
            border.color: Theme.borderColor
            border.width: 1
            radius: Theme.radiusSmall
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Theme.spacingM
                Layout.rightMargin: Theme.spacingM
                Layout.topMargin: Theme.spacingM
                Layout.bottomMargin: Theme.spacingS
                Label {
                    text: qsTr("通知")
                    font.pixelSize: Theme.fontSizeBody
                    font.bold: true
                    color: Theme.textPrimary
                }
                Item { Layout.fillWidth: true }
                Label {
                    text: root.unreadCount > 0
                          ? qsTr("%1 条未读").arg(root.unreadCount)
                          : qsTr("暂无未读")
                    font.pixelSize: Theme.fontSizeHint
                    color: Theme.textSecondary
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Theme.borderColor
            }

            ListView {
                id: notifList
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 120
                clip: true
                model: notifModel
                spacing: 0
                ScrollBar.vertical: ScrollBar {}

                delegate: Column {
                    width: notifList.width
                    spacing: 0

                    required property int index
                    required property string kind
                    required property int read
                    required property string time
                    required property string title
                    required property string detail

                    readonly property bool isUnread: read === 0

                    Rectangle {
                        width: parent.width
                        implicitHeight: entryRow.implicitHeight + Theme.spacingM * 2
                        color: isUnread ? Theme.logStatInfoBg : Theme.surfaceColor

                        RowLayout {
                            id: entryRow
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: Theme.spacingM
                            spacing: Theme.spacingS

                            Rectangle {
                                Layout.alignment: Qt.AlignTop
                                implicitWidth: 36
                                implicitHeight: 36
                                radius: 18
                                color: kind === "success" ? Theme.successColor
                                       : (kind === "warning" ? Theme.warningColor : Theme.infoColor)
                                SVG {
                                    anchors.centerIn: parent
                                    width: 18
                                    height: 18
                                    iconName: kind === "success" ? "check"
                                            : (kind === "warning" ? "alert" : "info")
                                    iconColor: "#ffffff"
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Label {
                                    text: title
                                    font.pixelSize: Theme.fontSizeSmall
                                    font.bold: true
                                    color: Theme.textPrimary
                                    wrapMode: Text.WordWrap
                                    Layout.fillWidth: true
                                }
                                Label {
                                    text: detail
                                    font.pixelSize: Theme.fontSizeHint
                                    color: Theme.textSecondary
                                    wrapMode: Text.WordWrap
                                    Layout.fillWidth: true
                                }
                                Label {
                                    text: time
                                    font.pixelSize: Theme.fontSizeHint
                                    color: Theme.textSecondary
                                    Layout.topMargin: 2
                                }
                            }

                            Rectangle {
                                Layout.alignment: Qt.AlignTop
                                Layout.topMargin: 6
                                visible: isUnread
                                implicitWidth: 6
                                implicitHeight: 6
                                radius: 3
                                color: Theme.inesaPrimaryBlue
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (read === 0)
                                    notifModel.setProperty(index, "read", 1)
                                root.notificationSelected(index, {
                                    kind: kind,
                                    time: time,
                                    title: title,
                                    detail: detail
                                })
                            }
                        }
                    }

                    Rectangle {
                        visible: index < notifModel.count - 1
                        width: parent.width
                        height: 1
                        color: Theme.borderColor
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Theme.borderColor
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Theme.spacingM
                Layout.rightMargin: Theme.spacingM
                Layout.topMargin: Theme.spacingS
                Layout.bottomMargin: Theme.spacingM

                Label {
                    id: markAllLink
                    text: qsTr("全部标记为已读")
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.inesaPrimaryBlue
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            for (var i = 0; i < notifModel.count; ++i)
                                notifModel.setProperty(i, "read", 1)
                            root.markAllReadRequested()
                        }
                    }
                }
                Item { Layout.fillWidth: true }
            }
        }
    }
}
