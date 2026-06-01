import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

Item {
    id: root
    Layout.fillWidth: true
    Layout.fillHeight: true

    signal loginSucceeded()

    property string errorMessage: ""
    readonly property bool brandReady: typeof brandConfig !== "undefined" && brandConfig
    readonly property url resolvedLoginIcon: {
        const u = brandReady && brandConfig.loginIconUrl ? brandConfig.loginIconUrl : ""
        if (u && u.toString().length)
            return u
        return "qrc:/qt/qml/qtbase/framework/qml/assets/login_icon.png"
    }
    readonly property string loginTitleZhText: brandReady && brandConfig.loginTitleZh.length
        ? brandConfig.loginTitleZh : qsTr("电化学工作站")
    readonly property string loginTitleEnText: brandReady && brandConfig.loginTitleEn.length
        ? brandConfig.loginTitleEn : qsTr("Electrochemical Workstation")
    readonly property string loginVersionText: brandReady && brandConfig.welcomeVersionText.length
        ? brandConfig.welcomeVersionText : qsTr("V3.2.1")
    readonly property string loginFooterLeftText: brandReady && brandConfig.loginFooterLeft.length
        ? brandConfig.loginFooterLeft : qsTr("请使用授权账户登录系统")
    readonly property string loginFooterRightText: brandReady && brandConfig.loginFooterRight.length
        ? brandConfig.loginFooterRight
        : (brandReady && brandConfig.copyrightText.length
            ? brandConfig.copyrightText
            : qsTr("Copyright © 2026 All Rights Reserved"))

    function attemptLogin() {
        const u = usernameField.text.trim()
        const p = passwordField.text
        errorMessage = ""

        if (!u.length || !p.length) {
            errorMessage = qsTr("请输入用户名和密码")
            return
        }

        if (typeof databaseManager !== "undefined" && databaseManager) {
            if (!databaseManager.authenticate(u, p)) {
                errorMessage = qsTr("用户名或密码错误")
                return
            }
            root.loginSucceeded()
            return
        }

        if (u === "admin" && p === "admin") {
            root.loginSucceeded()
        } else {
            errorMessage = qsTr("用户名或密码错误")
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: Theme.inesaPrimaryBlue

            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#2F6FAE" }
                    GradientStop { position: 1.0; color: "#285F96" }
                }
            }

            Column {
                anchors.centerIn: parent
                spacing: 14

                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 160
                    height: 160
                    source: root.resolvedLoginIcon
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    asynchronous: true
                }

                Text {
                    width: 460
                    horizontalAlignment: Text.AlignHCenter
                    text: root.loginTitleZhText
                    font.pixelSize: 42
                    font.weight: Font.Medium
                    color: "#FFFFFF"
                }

                Text {
                    width: 460
                    horizontalAlignment: Text.AlignHCenter
                    text: root.loginTitleEnText
                    font.pixelSize: 24
                    color: "#E6F2FF"
                }

                Item { width: 1; height: 20 }

                Text {
                    width: 460
                    horizontalAlignment: Text.AlignHCenter
                    text: qsTr("专业 · 精准 · 可靠")
                    font.pixelSize: 16
                    color: "#CDE2F8"
                }

                Text {
                    width: 460
                    horizontalAlignment: Text.AlignHCenter
                    text: root.loginVersionText
                    font.pixelSize: 14
                    color: "#CDE2F8"
                }
            }
        }

        Rectangle {
            Layout.preferredWidth: 520
            Layout.fillHeight: true
            color: "#FFFFFF"

            Column {
                width: parent.width - 128
                anchors.leftMargin: 64
                anchors.rightMargin: 64
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0

                Text {
                    text: qsTr("用户登录")
                    font.pixelSize: 32
                    font.weight: Font.Medium
                    color: "#1F2937"
                }

                Item { width: 1; height: 14 }

                Rectangle {
                    width: 64
                    height: 4
                    color: Theme.inesaPrimaryBlue
                }

                Item { width: 1; height: 36 }

                Text {
                    text: qsTr("用户名")
                    font.pixelSize: 14
                    color: "#374151"
                }

                Item { width: 1; height: 10 }

                Rectangle {
                    width: parent.width
                    height: 48
                    radius: 8
                    color: "#FFFFFF"
                    border.width: 1
                    border.color: usernameField.activeFocus ? Theme.inesaPrimaryBlue : "#D1D5DB"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 10

                        SVG {
                            Layout.preferredWidth: 18
                            Layout.preferredHeight: 18
                            iconName: "user"
                            iconColor: "#9CA3AF"
                        }

                        TextField {
                            id: usernameField
                            Layout.fillWidth: true
                            placeholderText: qsTr("请输入用户名")
                            font.pixelSize: 14
                            background: Item {}
                            leftPadding: 0
                            onAccepted: root.attemptLogin()
                        }
                    }
                }

                Item { width: 1; height: 20 }

                Text {
                    text: qsTr("密码")
                    font.pixelSize: 14
                    color: "#374151"
                }

                Item { width: 1; height: 10 }

                Rectangle {
                    width: parent.width
                    height: 48
                    radius: 8
                    color: "#FFFFFF"
                    border.width: 1
                    border.color: passwordField.activeFocus ? Theme.inesaPrimaryBlue : "#D1D5DB"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 10

                        SVG {
                            Layout.preferredWidth: 18
                            Layout.preferredHeight: 18
                            iconName: "lock"
                            iconColor: "#9CA3AF"
                        }

                        TextField {
                            id: passwordField
                            Layout.fillWidth: true
                            placeholderText: qsTr("请输入密码")
                            font.pixelSize: 14
                            echoMode: TextInput.Password
                            background: Item {}
                            leftPadding: 0
                            onAccepted: root.attemptLogin()
                        }
                    }
                }

                Item { width: 1; height: 20 }

                Rectangle {
                    width: parent.width
                    visible: root.errorMessage.length > 0
                    color: "#FEF2F2"
                    border.width: 1
                    border.color: "#FECACA"
                    radius: 8
                    implicitHeight: 42

                    Text {
                        anchors.centerIn: parent
                        text: root.errorMessage
                        color: "#DC2626"
                        font.pixelSize: 14
                    }
                }

                Item { width: 1; height: root.errorMessage.length > 0 ? 16 : 0 }

                Rectangle {
                    width: parent.width
                    height: 48
                    radius: 8
                    color: loginBtn.pressed ? "#1B5E93" : Theme.inesaPrimaryBlue

                    Row {
                        anchors.centerIn: parent
                        spacing: 8

                        SVG {
                            width: 18
                            height: 18
                            iconName: "logIn"
                            iconColor: "#FFFFFF"
                        }

                        Text {
                            text: qsTr("登录系统")
                            color: "#FFFFFF"
                            font.pixelSize: 16
                        }
                    }

                    MouseArea {
                        id: loginBtn
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.attemptLogin()
                    }
                }

                Item { width: 1; height: 16 }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: root.loginFooterLeftText
                    color: "#6B7280"
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                }

                Rectangle {
                    width: parent.width
                    height: 1
                    color: "#E5E7EB"
                }

                Item { width: 1; height: 14 }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: root.loginFooterRightText
                    color: "#9CA3AF"
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                }
            }
        }
    }
}
