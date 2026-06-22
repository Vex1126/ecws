import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

Rectangle {
    id: topNavBar
    color: Theme.surfaceColor

    property real contentLeftMargin: 220
    property real contentRightMargin: 200
    property string sessionUserLabel: ""
    /// 非首页：顶栏中间显示当前页标题与「返回主页」
    property string viewTitle: ""
    property bool showBackToHome: false
    /// 首页时与文件区同一行：Chrome 式工作区标签
    property bool showInesaChromeTabs: false
    property var inesaTabModel: null
    property var inesaHostWindow: null
    readonly property alias inesaStrip: inesaChromeStrip

    signal changePasswordRequested()
    signal logoutRequested()
    signal quickActionTriggered(string action)
    signal backToHomeRequested()
    /// Inesa 标签拖出独立窗
    signal inesaTabTearOffRequested(int index, real globalX, real globalY)
    /// 新标签
    signal inesaNewWorkTabRequested()

    Item {
        anchors.fill: parent

        // 左：文件与快捷（z 需高于 menuCenterArea，避免被挡）
        RowLayout {
            id: topLeftBar
            z: 3
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            SVG {
                width: 20
                height: 20
                iconName: "menu"
                iconColor: Theme.textPrimary
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: fileMenuPopup.open()
                }
            }

            FigmaButton {
                id: fileMenuBtn
                text: qsTr("文件")
                flat: true
                font.pixelSize: Theme.fontSizeBody
                contentItem: Label {
                    text: fileMenuBtn.text
                    font.pixelSize: Theme.fontSizeBody
                    color: Theme.textPrimary
                    verticalAlignment: Text.AlignVCenter
                }
                onClicked: fileMenuPopup.open()
            }

            Rectangle {
                width: 1
                height: 24
                color: Theme.borderColor
                opacity: 0.9
            }

            Repeater {
                model: [
                    { iconName: "save", action: "save" },
                    { iconName: "openFolder", action: "open_project" },
                    { iconName: "print", action: "print" },
                    { iconName: "copy", action: "copy" }
                ]
                delegate: Rectangle {
                    required property var modelData
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    implicitWidth: 28
                    implicitHeight: 28
                    radius: Theme.radiusSmall
                    color: iconMouse.pressed ? "#E6E6E6" : (iconMouse.containsMouse ? "#F5F5F5" : "transparent")

                    SVG {
                        anchors.centerIn: parent
                        width: 18
                        height: 18
                        iconName: modelData.iconName
                        iconColor: Theme.textPrimary
                    }

                    MouseArea {
                        id: iconMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: topNavBar.quickActionTriggered(modelData.action)
                    }
                }
            }
        }

        // 中：INESA 工作区标签（首页）或 子页标题 + 返回
        Item {
            id: menuCenterArea
            x: contentLeftMargin
            width: Math.max(0, topNavBar.width - contentLeftMargin - contentRightMargin)
            height: topNavBar.height
            z: 1
            RowLayout {
                anchors.fill: parent; anchors.margins: 2; spacing: 6
                RowLayout {
                    visible: showBackToHome
                    Layout.fillWidth: true
                    spacing: 8
                    Label {
                        text: topNavBar.viewTitle
                        font.pixelSize: Theme.fontSizeBody
                        font.bold: true
                        color: Theme.textPrimary
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    FigmaButton {
                        text: qsTr("返回 INESA 主页")
                        font.pixelSize: Theme.fontSizeHint
                        flat: true
                        onClicked: backToHomeRequested()
                    }
                }
                ChromeTabStrip {
                    id: inesaChromeStrip
                    visible: showInesaChromeTabs && inesaTabModel
                    model: inesaTabModel
                    hostWindow: inesaHostWindow
                    tearBoundsItem: topNavBar
                    height: 34; Layout.preferredWidth: 200; Layout.fillWidth: true
                    onTabCloseRequested: function (ix) {
                        if (!inesaTabModel || inesaTabModel.count <= 1)
                            return
                        inesaTabModel.remove(ix, 1)
                        if (inesaChromeStrip.currentIndex >= inesaTabModel.count)
                            inesaChromeStrip.currentIndex = Math.max(0, inesaTabModel.count - 1)
                    }
                    onTabTearOffRequested: function (ix, gx, gy) { inesaTabTearOffRequested(ix, gx, gy) }
                }
                ToolButton {
                    visible: showInesaChromeTabs; text: "＋"; width: 32; height: 32; font.pixelSize: 15; flat: true
                    onClicked: inesaNewWorkTabRequested()
                }
            }
        }

        // 右：用户
        RowLayout {
            id: topRightBar
            z: 2
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.spacingS

            Rectangle {
                id: userNameBadge
                visible: topNavBar.sessionUserLabel.length > 0
                color: "transparent"
                border.color: Theme.primaryColor
                border.width: 1
                radius: height / 2
                implicitHeight: 28
                implicitWidth: userNameLabel.implicitWidth + 20

                Text {
                    id: userNameLabel
                    anchors.centerIn: parent
                    text: topNavBar.sessionUserLabel
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.primaryColor
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: userMenuPopup.open()
                }
            }
        }

        Popup {
            id: fileMenuPopup
            parent: topNavBar
            modal: false
            focus: true
            closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
            padding: 0
            width: 260

            onOpened: {
                var p = fileMenuBtn.mapToItem(topNavBar, 0, fileMenuBtn.height + 6)
                x = Math.max(8, Math.min(p.x, topNavBar.width - width - 8))
                y = p.y
            }

            background: Rectangle {
                color: Theme.surfaceColor
                border.color: Theme.borderColor
                border.width: 1
                radius: Theme.radiusSmall
            }

            contentItem: Column {
                width: fileMenuPopup.width
                spacing: 0

                Repeater {
                    model: [
                        { iconName: "plus", text: qsTr("新建项目"), shortcut: "Ctrl+N", action: "new_project", separator: false },
                        { iconName: "openFolder", text: qsTr("打开项目"), shortcut: "", action: "open_project", separator: false },
                        { iconName: "file", text: qsTr("打开文件"), shortcut: "", action: "open_file", separator: true },
                        { iconName: "save", text: qsTr("保存"), shortcut: "Ctrl+S", action: "save", separator: false },
                        { iconName: "save", text: qsTr("另存为"), shortcut: "Ctrl+Shift+S", action: "save_as", separator: true },
                        { iconName: "upload", text: qsTr("导入"), shortcut: "Ctrl+I", action: "import", separator: false },
                        { iconName: "download", text: qsTr("导出"), shortcut: "Ctrl+E", action: "export", separator: true },
                        { iconName: "user", text: qsTr("用户管理"), shortcut: "", action: "nav_user", separator: true },
                        { iconName: "shield", text: qsTr("角色管理"), shortcut: "", action: "nav_role", separator: false },
                        { iconName: "info", text: qsTr("关于"), shortcut: "", action: "nav_about", separator: true },
                        { iconName: "gear", text: qsTr("系统设置"), shortcut: "", action: "settings", separator: true },
                        { iconName: "logout", text: qsTr("退出"), shortcut: "Alt+F4", action: "exit", separator: false }
                    ]
                    delegate: Item {
                        required property var modelData
                        width: parent.width
                        height: 40 + (modelData.separator ? 1 : 0)

                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            height: 40
                            color: rowMouse.containsMouse ? "#F5F5F5" : "transparent"

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                spacing: 10

                                SVG {
                                    width: 16
                                    height: 16
                                    iconName: modelData.iconName
                                    iconColor: modelData.action === "exit" ? Theme.errorColor : Theme.textSecondary
                                }
                                Label {
                                    text: modelData.text
                                    font.pixelSize: Theme.fontSizeBody
                                    color: modelData.action === "exit" ? Theme.errorColor : Theme.textPrimary
                                    Layout.fillWidth: true
                                    verticalAlignment: Text.AlignVCenter
                                }
                                Label {
                                    visible: modelData.shortcut.length > 0
                                    text: modelData.shortcut
                                    font.pixelSize: Theme.fontSizeBody
                                    color: Theme.textSecondary
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }

                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    fileMenuPopup.close()
                                    topNavBar.quickActionTriggered(modelData.action)
                                    if (modelData.action === "exit")
                                        topNavBar.logoutRequested()
                                }
                            }
                        }

                        Rectangle {
                            visible: modelData.separator
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 1
                            color: Theme.borderColor
                        }
                    }
                }
            }
        }

        Popup {
            id: userMenuPopup
            parent: topNavBar
            modal: false
            focus: true
            closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
            padding: 0
            width: 140

            onOpened: {
                const gx = userNameBadge.mapToItem(topNavBar, userNameBadge.width - width, userNameBadge.height)
                x = Math.max(8, Math.min(gx.x, topNavBar.width - width - 8))
                y = userNameBadge.mapToItem(topNavBar, 0, userNameBadge.height).y
            }

            background: Rectangle {
                color: Theme.surfaceColor
                border.color: Theme.borderColor
                border.width: 1
                radius: Theme.radiusSmall
            }

            contentItem: Column {
                width: userMenuPopup.width
                padding: 0
                spacing: 0

                Rectangle {
                    width: parent.width
                    height: 40
                    color: pwdMouse.containsMouse ? "#F5F5F5" : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: qsTr("修改密码")
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.textPrimary
                    }
                    MouseArea {
                        id: pwdMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            userMenuPopup.close()
                            topNavBar.changePasswordRequested()
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.borderColor
                }

                Rectangle {
                    width: parent.width
                    height: 40
                    color: outMouse.containsMouse ? "#F5F5F5" : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: qsTr("退出")
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.textPrimary
                    }
                    MouseArea {
                        id: outMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            userMenuPopup.close()
                            topNavBar.logoutRequested()
                        }
                    }
                }
            }
        }
    }
}
