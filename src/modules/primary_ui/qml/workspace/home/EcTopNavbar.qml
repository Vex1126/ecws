import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import qtbase
import QmlBenchtop 1.0
import Ms.ExperimentsSeq 1.0
import Ms.PrimaryUI 1.0

Rectangle {
    id: root
    height: 64
    color: Theme.inesaPrimaryBlue
    clip: false
    z: 100

    property var hostWindow: ApplicationWindow.window
    property string versionText: qsTr("Electrochemical Workstation V3.2.1")
    property string userName: qsTr("张研究员")
    property string userRole: qsTr("系统管理员")
    property bool darkMode: false
    property bool userMenuOpen: false

    readonly property var runningSequences: ExperimentSequenceStore.runningSequences
    readonly property bool hasRunningSequences: runningSequences.length > 0
    readonly property bool multipleRunning: runningSequences.length > 1
    readonly property var primaryRunning: hasRunningSequences ? runningSequences[0] : ({})

    function runningChannelsText() {
        var parts = []
        for (var i = 0; i < runningSequences.length; ++i)
            parts.push("CH" + (Number(runningSequences[i].channelId || 0) + 1))
        return parts.join(" \u2022 ")
    }

    function primaryRunningDetailText() {
        if (!hasRunningSequences || multipleRunning)
            return ""
        var seq = primaryRunning
        return qsTr("CH%1 - %2 \u2022 步骤 %3/%4")
            .arg(Number(seq.channelId || 0) + 1)
            .arg(String(seq.sequenceName || ""))
            .arg(Number(seq.currentStep || 1))
            .arg(Number(seq.totalSteps || 0))
    }

    signal navigateHomeRequested()
    signal navigateToSequenceRequested()
    signal notificationsClicked()
    signal userClicked()
    signal themeToggleRequested()
    signal settingsClicked()
    signal profileClicked()
    signal accountSettingsClicked()
    signal permissionsClicked()
    signal operationLogsClicked()
    signal logoutClicked()

    MouseArea {
        z: -1
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: brandColumn.width + 48
        acceptedButtons: Qt.LeftButton
        onDoubleClicked: {
            if (!hostWindow)
                return
            if (hostWindow.visibility === Window.Maximized)
                hostWindow.showNormal()
            else
                hostWindow.showMaximized()
        }
        onPressed: function(e) {
            if (e.button === Qt.LeftButton && hostWindow)
                hostWindow.startSystemMove()
        }
    }

    RowLayout {
        id: topRow
        anchors.fill: parent
        anchors.leftMargin: 24
        anchors.rightMargin: 0
        spacing: 16

        RowLayout {
            id: brandColumn
            Layout.alignment: Qt.AlignVCenter
            spacing: 12

            Rectangle {
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                radius: 6
                color: "#26FFFFFF"

                Rectangle {
                    anchors.centerIn: parent
                    width: 20
                    height: 20
                    radius: 4
                    color: "transparent"
                    border.width: 2
                    border.color: "#FFFFFF"
                }
            }

            Column {
                spacing: 2

                Label {
                    text: qsTr("电化学工作站控制系统")
                    color: "#FFFFFF"
                    font.pixelSize: 16
                    font.weight: Font.Medium
                }

                Label {
                    text: root.versionText
                    color: "#B3FFFFFF"
                    font.pixelSize: 12
                }
            }

        Rectangle {
            Layout.preferredWidth: 1
                Layout.preferredHeight: 32
            color: "#33FFFFFF"
        }

            Rectangle {
                Layout.preferredHeight: 36
                Layout.preferredWidth: 84
                radius: 8
                color: homeMouse.containsMouse ? "#33FFFFFF" : "#1AFFFFFF"

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 6
                    SVG {
                        Layout.preferredWidth: 16
                        Layout.preferredHeight: 16
                        iconName: "home"
                        iconColor: "#FFFFFF"
                        strokeWidth: 1.8
                    }
                    Label {
                        text: qsTr("主页")
                        color: "#FFFFFF"
                        font.pixelSize: 14
                        font.weight: Font.Medium
                    }
                }

                MouseArea {
                    id: homeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.navigateHomeRequested()
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 48

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton
                visible: !root.hasRunningSequences
                onDoubleClicked: {
                    if (!hostWindow)
                        return
                    if (hostWindow.visibility === Window.Maximized)
                        hostWindow.showNormal()
                    else
                        hostWindow.showMaximized()
                }
                onPressed: function(e) {
                    if (e.button === Qt.LeftButton && hostWindow)
                        hostWindow.startSystemMove()
                }
            }

            Rectangle {
                id: runningCard
                visible: root.hasRunningSequences
                anchors.centerIn: parent
                height: 48
                width: runningCardCol.implicitWidth + 40
                radius: 8
                color: "#FF7D00"

                property real pulseOpacity: 1.0
                opacity: pulseOpacity

                SequentialAnimation on pulseOpacity {
                    running: root.hasRunningSequences
                    loops: Animation.Infinite
                    NumberAnimation { to: 0.82; duration: 700; easing.type: Easing.InOutQuad }
                    NumberAnimation { to: 1.0; duration: 700; easing.type: Easing.InOutQuad }
                }

                RowLayout {
                    id: runningCardCol
                    anchors.centerIn: parent
                    spacing: 10

                    Item {
                        Layout.preferredWidth: 20
                        Layout.preferredHeight: 20

                        SVG {
                            anchors.centerIn: parent
                            width: 20
                            height: 20
                            iconName: "activity"
                            iconColor: "#FFFFFF"
                            strokeWidth: 2.5
                        }

                        Rectangle {
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.rightMargin: -2
                            anchors.topMargin: -2
                            width: 10
                            height: 10
                            radius: 5
                            color: "#00B42A"
                            border.width: 0

                            Rectangle {
                                anchors.centerIn: parent
                                width: 10
                                height: 10
                                radius: 5
                                color: "#00B42A"
                                opacity: 0.45
                                SequentialAnimation on scale {
                                    running: root.hasRunningSequences
                                    loops: Animation.Infinite
                                    NumberAnimation { from: 1.0; to: 2.0; duration: 900; easing.type: Easing.OutQuad }
                                    NumberAnimation { from: 2.0; to: 1.0; duration: 0 }
                                }
                                SequentialAnimation on opacity {
                                    running: root.hasRunningSequences
                                    loops: Animation.Infinite
                                    NumberAnimation { from: 0.75; to: 0; duration: 900; easing.type: Easing.OutQuad }
                                    NumberAnimation { from: 0; to: 0.75; duration: 0 }
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        spacing: 2

                        Label {
                            text: qsTr("实验序列运行中...")
                            color: "#FFFFFF"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }

                        Label {
                            visible: root.multipleRunning
                            text: root.runningChannelsText()
                            color: "#E6FFFFFF"
                            font.pixelSize: 11
                        }

                        Label {
                            visible: !root.multipleRunning
                            text: root.primaryRunningDetailText()
                            color: "#E6FFFFFF"
                            font.pixelSize: 11
                            elide: Text.ElideRight
                            Layout.maximumWidth: 360
                        }
                    }
                }

                MouseArea {
                    id: runningCardMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.navigateToSequenceRequested()
                    ToolTip.visible: containsMouse
                    ToolTip.text: qsTr("点击查看实验序列")
                    ToolTip.delay: 400
                }
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: 12

            Rectangle {
                Layout.preferredHeight: 28
                radius: 6
                color: "#334CAF50"
                border.width: 1
                border.color: "#664CAF50"
                Layout.preferredWidth: 62

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 6
                    Rectangle {
                        width: 8
                        height: 8
                        radius: 4
                        color: "#4CAF50"
                        opacity: 1.0
                        SequentialAnimation on opacity {
                            running: true
                            loops: Animation.Infinite
                            NumberAnimation { to: 0.35; duration: 700 }
                            NumberAnimation { to: 1.0; duration: 700 }
                        }
                    }
                    Label {
                        text: qsTr("在线")
                        color: "#FFFFFF"
                        font.pixelSize: 12
                        font.weight: Font.Medium
                    }
                }
            }

            Rectangle {
                Layout.preferredWidth: 1
                Layout.preferredHeight: 20
                color: "#33FFFFFF"
            }

            ToolButton {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                onClicked: root.notificationsClicked()
                contentItem: SVG {
                    anchors.centerIn: parent
                    width: 20
                    height: 20
                    iconName: "bell"
                    iconColor: "#FFFFFF"
                    strokeWidth: 1.8
                }
                background: Rectangle {
                    radius: 6
                    color: parent.hovered ? "#1AFFFFFF" : "transparent"
                }
                Rectangle {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.rightMargin: 7
                    anchors.topMargin: 7
                    width: 8
                    height: 8
                    radius: 4
                    color: "#FF4D4F"
                    border.width: 2
                    border.color: Theme.inesaPrimaryBlue
                }
            }

            ToolButton {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                onClicked: root.settingsClicked()
                contentItem: SVG {
                    anchors.centerIn: parent
                    width: 20
                    height: 20
                    iconName: "settings"
                    iconColor: "#FFFFFF"
                    strokeWidth: 1.5
                }
                background: Rectangle {
                    radius: 6
                    color: parent.hovered ? "#1AFFFFFF" : "transparent"
                }
            }

            ToolButton {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                onClicked: root.themeToggleRequested()
                contentItem: SVG {
                    anchors.centerIn: parent
                    width: 20
                    height: 20
                    iconName: root.darkMode ? "sun" : "moon"
                    iconColor: "#FFFFFF"
                    strokeWidth: 1.5
                }
                background: Rectangle {
                    radius: 6
                    color: parent.hovered ? "#1AFFFFFF" : "transparent"
                }
            }

            Rectangle {
                Layout.preferredWidth: 1
                Layout.preferredHeight: 20
                color: "#33FFFFFF"
            }

            Item {
                id: userMenuHost
                Layout.preferredHeight: 36
                Layout.preferredWidth: 156

            Rectangle {
                id: userTrigger
                anchors.fill: parent
                radius: 8
                color: userMouse.containsMouse ? "#1AFFFFFF" : "transparent"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    Rectangle {
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        radius: 14
                        color: "#33FFFFFF"

                        SVG {
                            anchors.centerIn: parent
                            width: 16
                            height: 16
                            iconName: "user"
                            iconColor: "#FFFFFF"
                        }
                    }

                    Column {
                        Layout.fillWidth: true
                        spacing: 1
                        Label {
                            text: root.userName
                            color: "#FFFFFF"
                            font.pixelSize: 14
                        }
                        Label {
                            text: root.userRole
                            color: "#99FFFFFF"
                            font.pixelSize: 12
                        }
                    }

                    SVG {
                        Layout.preferredWidth: 14
                        Layout.preferredHeight: 14
                        iconName: "chevronDown"
                        iconColor: "#99FFFFFF"
                        strokeWidth: 1.8
                        opacity: userMouse.containsMouse || root.userMenuOpen ? 1.0 : 0.85
                        rotation: root.userMenuOpen ? 180 : 0
                        Behavior on opacity {
                            NumberAnimation {
                                duration: 120
                            }
                        }
                        Behavior on rotation {
                            NumberAnimation {
                                duration: 150
                            }
                        }
                    }
                }

                MouseArea {
                    id: userMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.userMenuOpen = !root.userMenuOpen
                }
            }

            EcUserMenu {
                visible: root.userMenuOpen
                z: 2000
                anchors.top: userMenuHost.bottom
                anchors.right: userMenuHost.right
                anchors.topMargin: 8
                userName: root.userName
                userRole: root.userRole
                onCloseRequested: root.userMenuOpen = false
                onProfileClicked: root.profileClicked()
                onAccountSettingsClicked: root.accountSettingsClicked()
                onPermissionsClicked: root.permissionsClicked()
                onOperationLogsClicked: root.operationLogsClicked()
                onLogoutClicked: root.logoutClicked()
            }
            }

            Rectangle {
                Layout.preferredWidth: 1
                Layout.preferredHeight: 20
                color: "#33FFFFFF"
            }

            Row {
                Layout.alignment: Qt.AlignVCenter
                spacing: 0

                EcWindowChromeControl {
                    host: root.hostWindow
                    controlKind: 0
                }
                EcWindowChromeControl {
                    host: root.hostWindow
                    controlKind: 1
                }
                EcWindowChromeControl {
                    host: root.hostWindow
                    controlKind: 2
                }
            }
        }
    }

    Keys.onEscapePressed: function(event) {
        if (root.userMenuOpen) {
            root.userMenuOpen = false
            event.accepted = true
        }
    }
}
