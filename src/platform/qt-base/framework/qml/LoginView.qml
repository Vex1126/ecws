import QtQuick
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

Item {
    id: root
    Layout.fillWidth: true
    Layout.fillHeight: true

    readonly property url resolvedLoginIcon: {
        const u = brandConfig.loginIconUrl
        if (u && u.toString().length)
            return u
        return Qt.resolvedUrl("assets/login_icon.png")
    }

    signal loginSucceeded()

    property string errorMessage: ""

    readonly property bool loginReady: userField.text.trim().length > 0 && passField.text.length > 0
    readonly property bool passwordReady: passField.text.length > 0

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: "#206DB1"

                Column {
                    anchors.centerIn: parent
                    width: Math.min(400, parent.width - 48)
                    spacing: 16

                    Image {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 200
                        height: 100
                        source: root.resolvedLoginIcon
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        asynchronous: true
                    }

                    Text {
                        width: parent.width
                        text: brandConfig.loginTitleZh
                        font.pixelSize: 36
                        color: "#FFFFFF"
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }
                    Text {
                        width: parent.width
                        text: brandConfig.loginTitleEn
                        font.pixelSize: 20
                        color: "#E8F1FA"
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }
                    Text {
                        width: parent.width
                        text: qsTr("专业 · 精准 · 可靠")
                        font.pixelSize: Theme.fontSizeSmall
                        color: "#D7E6F5"
                        horizontalAlignment: Text.AlignHCenter
                    }
                    Text {
                        width: parent.width
                        text: (brandConfig.welcomeVersionText && brandConfig.welcomeVersionText.length)
                            ? brandConfig.welcomeVersionText
                            : qsTr("版本 V0.1")
                        font.pixelSize: Theme.fontSizeCaption
                        color: "#D7E6F5"
                        horizontalAlignment: Text.AlignHCenter
                    }
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 8
                    color: "#33FFFFFF"
                }
            }

            Card {
                Layout.preferredWidth: 580
                Layout.minimumWidth: 360
                Layout.maximumWidth: 640
                Layout.fillHeight: true
                title: ""
                backgroundColor: "#FFFFFF"
                borderColor: "#E8EAED"
                borderWidth: 1
                radius: 0
                padding: 24
                shadowEnabled: false
                titleColor: Theme.textPrimary

                Column {
                    anchors.centerIn: parent
                    width: Math.min(380, parent.width - 48)
                    spacing: 0

                    Text {
                        text: qsTr("用户登录")
                        font.pixelSize: Theme.fontSizeH2
                        color: "#1A1A1A"
                    }
                    Item { width: 1; height: 8 }
                    Rectangle {
                        width: 48
                        height: 2
                        color: "#206DB1"
                    }
                    Item { width: 1; height: 20 }

                    Column {
                        width: parent.width
                        spacing: 16

                        Column {
                            width: parent.width
                            spacing: 8
                            Text {
                                text: qsTr("用户名")
                                font.pixelSize: Theme.fontSizeBody
                                color: "#333333"
                            }
                            Rectangle {
                                width: parent.width
                                height: 44
                                color: "#FFFFFF"
                                border.width: 1
                                border.color: userField.activeFocus ? "#206DB1" : "#D0D0D0"
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 8
                                    spacing: 0
                                    Item {
                                        Layout.preferredWidth: 28
                                        height: 28
                                        SVG { anchors.centerIn: parent; width: 18; height: 18; iconName: "user"; iconColor: "#999999" }
                                    }
                                    FigmaTextField {
                                        id: userField
                                        Layout.fillWidth: true
                                        leftPadding: 0
                                        placeholderText: qsTr("请输入用户名")
                                        font.pixelSize: Theme.fontSizeBody
                                        selectByMouse: true
                                        color: Theme.inputTextColor
                                        background: Item {}
                                        onAccepted: {
                                            if (root.loginReady)
                                                root.attemptLogin()
                                        }
                                    }
                                }
                            }
                        }

                        Column {
                            width: parent.width
                            spacing: 8
                            Text {
                                text: qsTr("密码")
                                font.pixelSize: Theme.fontSizeBody
                                color: "#333333"
                            }
                            Rectangle {
                                width: parent.width
                                height: 44
                                color: "#FFFFFF"
                                border.width: 1
                                border.color: passField.activeFocus ? "#206DB1" : "#D0D0D0"
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 8
                                    spacing: 0
                                    Item {
                                        Layout.preferredWidth: 28
                                        height: 28
                                        SVG { anchors.centerIn: parent; width: 18; height: 18; iconName: "lock"; iconColor: "#999999" }
                                    }
                                    FigmaTextField {
                                        id: passField
                                        Layout.fillWidth: true
                                        leftPadding: 0
                                        placeholderText: qsTr("请输入密码")
                                        font.pixelSize: Theme.fontSizeBody
                                        echoMode: TextInput.Password
                                        selectByMouse: true
                                        color: Theme.inputTextColor
                                        background: Item {}
                                        onAccepted: {
                                            if (root.loginReady)
                                                root.attemptLogin()
                                        }
                                    }
                                }
                            }
                        }

                        ValidationSummary {
                            width: parent.width
                            title: ""
                            messages: root.errorMessage.length > 0 ? [root.errorMessage] : []
                            surfaceColor: "#FFEBEE"
                            borderColor: "#FFCDD2"
                            textColor: "#C62828"
                            titleColor: "#C62828"
                            errorColor: "#C62828"
                        }

                        FigmaCheckBox {
                            id: rememberUsernameCheck
                            text: qsTr("记住用户名")
                            font.pixelSize: Theme.fontSizeSmall
                            onCheckedChanged: {
                                if (!checked) {
                                    userField.text = ""
                                    if (typeof databaseManager !== "undefined" && databaseManager) {
                                        databaseManager.setSetting("session.remember_username", "0")
                                        databaseManager.removeSetting("session.last_username")
                                    }
                                }
                            }
                        }

                        FigmaButton {
                            id: loginButton
                            width: parent.width
                            height: 44
                            text: qsTr("登录系统")
                            enabled: root.loginReady
                            onClicked: root.attemptLogin()

                            background: Rectangle {
                                radius: 0
                                color: {
                                    if (!root.passwordReady)
                                        return "#BDBDBD"
                                    if (!loginButton.enabled)
                                        return "#8FB3D6"
                                    if (loginButton.down)
                                        return "#174D7A"
                                    if (loginButton.hovered)
                                        return "#1A5A8F"
                                    return "#206DB1"
                                }
                            }

                            contentItem: Item {
                                Row {
                                    anchors.centerIn: parent
                                    spacing: 8
                                    SVG {
                                        width: 18; height: 18
                                        iconName: "logIn"
                                        iconColor: "#FFFFFF"
                                    }
                                    Text {
                                        text: loginButton.text
                                        color: "#FFFFFF"
                                        font.pixelSize: Theme.fontSizeBody
                                        font.family: loginButton.font.family
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                            }
                        }
                    }

                    Item { width: 1; height: 20 }

                    Rectangle {
                        width: parent.width
                        height: 1
                        color: "#E0E0E0"
                    }
                    Text {
                        width: parent.width
                        text: brandConfig.loginFooterLeft.length > 0
                            ? brandConfig.loginFooterLeft
                            : qsTr("请使用授权账户登录系统")
                        font.pixelSize: Theme.fontSizeCaption
                        color: "#999999"
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }
                    Item { width: 1; height: 8 }
                    Text {
                        width: parent.width
                        text: brandConfig.loginFooterRight.length
                            ? brandConfig.loginFooterRight
                            : qsTr("Copyright © 2026 All Rights Reserved")
                        font.pixelSize: Theme.fontSizeCaption
                        color: "#BBBBBB"
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }

    function refreshRememberedUser() {
        if (typeof databaseManager === "undefined" || !databaseManager)
            return
        var rem = databaseManager.getSetting("session.remember_username")
        rememberUsernameCheck.checked = rem === "1" || rem === "true"
        if (rememberUsernameCheck.checked) {
            var last = databaseManager.getSetting("session.last_username")
            if (last && last.length > 0)
                userField.text = last
        } else {
            userField.text = ""
        }
    }

    function resetFieldsOnLoginEntry() {
        root.errorMessage = ""
        passField.text = ""
        if (!rememberUsernameCheck.checked)
            userField.text = ""
    }

    Component.onCompleted: {
        refreshRememberedUser()
        resetFieldsOnLoginEntry()
    }

    onVisibleChanged: {
        if (visible)
            resetFieldsOnLoginEntry()
    }

    function attemptLogin() {
        var u = userField.text.trim()
        var p = passField.text
        if (typeof databaseManager === "undefined" || !databaseManager) {
            root.errorMessage = qsTr("数据库未连接")
            return
        }
        if (!databaseManager.authenticate(u, p)) {
            root.errorMessage = qsTr("用户名或密码错误")
            return
        }
        root.errorMessage = ""
        databaseManager.setSetting("session.remember_username", rememberUsernameCheck.checked ? "1" : "0")
        if (rememberUsernameCheck.checked)
            databaseManager.setSetting("session.last_username", u)
        else
            databaseManager.removeSetting("session.last_username")
        passField.text = ""
        root.loginSucceeded()
    }
}
