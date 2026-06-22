import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

Item {
    id: root

    property alias basicData: basicDataProxy.basicData
    property var permissionGroups: []
    /// 侧栏底部按钮（只读展示权限时隐藏）
    property bool showPermissionFooter: false
    property string title: "用户详情"
    property var basicFields: [
        { label: "用户名: ", value: function(u) { return u ? u.username : "" } },
        { label: "姓名: ", value: function(u) { return u ? u.name : "" } },
        { label: "角色: ", value: function(u) { return u ? u.role : "" } },
        { label: "部门: ", value: function(u) { return u ? u.department : "" } },
        { label: "邮箱: ", value: function(u) { return u ? u.email : "" } },
        { label: "电话: ", value: function(u) { return u ? u.phone : "" } },
        { label: "创建日期: ", value: function(u) { return u ? u.createDate : "" } },
        { label: "最后登录: ", value: function(u) { return u ? u.lastLogin : "" } }
    ]

    QtObject {
        id: basicDataProxy
        property var basicData: null
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 4
        color: "#F5F5F5"
        radius: 4
        border.color: "#D0D0D0"
        clip: true

        Rectangle {
            id: userDetailHeader
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: 49
            color: "#F5F5F5"
            border.color: "#D0D0D0"
            border.width: 1

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                Text {
                    text: root.title
                    font.pixelSize: 15
                    font.bold: true
                    color: Theme.textPrimary
                }
                Item { Layout.fillWidth: true }
                SVG {
                    width: 16
                    height: 16
                    iconName: "close"
                    iconColor: Theme.textSecondary
                }
            }
        }

        Rectangle {
            id: permissionFooter
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: root.showPermissionFooter ? 56 : 0
            visible: root.showPermissionFooter
            color: "#F5F5F5"
            border.color: "#D0D0D0"
            border.width: 1

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: Theme.spacingS
                Item { Layout.fillWidth: true }
                FigmaButton { text: "取消"; Layout.preferredHeight: 36 }
                IconButton {
                    text: "保存权限"
                    iconName: "save"
                    Layout.preferredHeight: 36
                }
            }
        }

        ScrollView {
            id: permissionScrollView
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: userDetailHeader.bottom
            anchors.bottom: root.showPermissionFooter ? permissionFooter.top : parent.bottom
            clip: true
            ScrollBar.vertical.policy: ScrollBar.AsNeeded
            background: Rectangle {
                color: "white"
                border.color: "#D0D0D0"
                border.width: 1
            }

            Rectangle {
                width: permissionScrollView.width
                color: "transparent"

                Column {
                    id: userDetailContent
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: Theme.spacingM

                    readonly property var u: basicDataProxy.basicData || null

                    Text {
                        text: "基本信息"
                        font.pixelSize: 13
                        font.bold: true
                        color: Theme.textSecondary
                    }
                    Rectangle { width: parent.width; height: 8 }
                    Rectangle { width: parent.width; height: 1; color: "#D0D0D0" }
                    Rectangle { width: parent.width; height: 12 }
                    Repeater {
                        model: root.basicFields
                        delegate: Column {
                            width: parent.width
                            spacing: 0

                            RowLayout {
                                width: parent.width
                                Text {
                                    text: modelData.label
                                    font.pixelSize: Theme.fontSizeCaption
                                    color: Theme.textSecondary
                                    Layout.preferredWidth: 70
                                }
                                Text {
                                    text: modelData.value(userDetailContent.u)
                                    font.pixelSize: Theme.fontSizeSmall
                                    color: Theme.textPrimary
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }
                            }
                            Rectangle { width: parent.width; height: 8 }
                        }
                    }
                    Rectangle { width: parent.width; height: 16 }
                    Text {
                        text: "仪器操作权限"
                        font.pixelSize: Theme.fontSizeBody
                        font.bold: true
                        color: Theme.textPrimary
                    }

                    Rectangle { width: parent.width; height: 8 }
                    Rectangle { width: parent.width; height: 1; color: "#D0D0D0" }
                    Rectangle { width: parent.width; height: 12 }
                    ColumnLayout {
                        width: parent.width
                        spacing: Theme.spacingM

                        Repeater {
                            model: root.permissionGroups
                            delegate: Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: (modelData.items ? modelData.items.length : 0) * 28 + 44
                                color: Theme.surfaceColor
                                radius: 4
                                border.color: "#D0D0D0"
                                border.width: 1

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: Theme.spacingM
                                    spacing: Theme.spacingS

                                    Text {
                                        text: modelData.name
                                        font.pixelSize: Theme.fontSizeSmall
                                        font.bold: true
                                        color: Theme.textPrimary
                                    }
                                    Repeater {
                                        model: modelData.items
                                        delegate: FigmaCheckBox {
                                            text: modelData.label
                                            checked: modelData.checked
                                            font.pixelSize: Theme.fontSizeSmall
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
