import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0
import Ms.PrimaryUI 1.0

Rectangle {
    id: root
    color: Theme.surfaceColor
    border.width: 0
    implicitWidth: collapsed ? 64 : 240

    signal actionTriggered(string actionId)
    signal toggleRequested()
    property int onlineDevices: 0
    property int totalDevices: 0
    property int activeChannels: 0
    property bool collapsed: false
    property int activeIndex: -1

    property var menuItems: [
        { icon: "database", title: qsTr("设备管理"), actionId: "mgmt_config" },
        { icon: "flaskConical", title: qsTr("实验方法"), actionId: "acq_ms_method" },
        { icon: "folderOpen", title: qsTr("数据文件"), actionId: "proc_explorer" },
        { icon: "helpCircle", title: qsTr("帮助系统"), actionId: "content_help" }
    ]

    Behavior on implicitWidth {
        NumberAnimation {
            duration: 300
            easing.type: Easing.OutCubic
        }
    }

    Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 1
        color: Theme.borderColor
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            Item {
                anchors.fill: parent

                Column {
                    id: menuColumn
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.topMargin: 16
                    anchors.bottom: statusSection.visible ? statusSection.top : parent.bottom
                    anchors.bottomMargin: 8
                    spacing: 0

                Repeater {
                    model: root.menuItems

                    delegate: Item {
                        required property var modelData
                        required property int index

                        width: parent ? parent.width : root.width
                        height: 56
                        Rectangle {
                            id: menuButtonBg
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.verticalCenter: parent.verticalCenter
                            width: root.collapsed ? 40 : (parent.width - 16)
                            height: 48
                            radius: 8
                            color: menuMouseArea.containsMouse
                                   ? "#F3F6FA"
                                   : (index === root.activeIndex ? "#EAF2FF" : "transparent")

                            SVG {
                                anchors.centerIn: parent
                                visible: root.collapsed
                                width: 20
                                height: 20
                                iconName: modelData.icon
                                iconColor: index === root.activeIndex ? Theme.inesaPrimaryBlue : Theme.textPrimary
                                strokeWidth: 1.5
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                spacing: 10
                                visible: !root.collapsed

                                Item {
                                    Layout.fillWidth: root.collapsed
                                }

                                SVG {
                                    Layout.alignment: Qt.AlignVCenter
                                    Layout.preferredWidth: 20
                                    Layout.preferredHeight: 20
                                    iconName: modelData.icon
                                    iconColor: index === root.activeIndex ? Theme.inesaPrimaryBlue : Theme.textPrimary
                                    strokeWidth: 1.5
                                }

                                Label {
                                    visible: !root.collapsed
                                    Layout.fillWidth: !root.collapsed
                                    text: modelData.title
                                    font.pixelSize: 14
                                    font.weight: Font.Medium
                                    color: index === root.activeIndex ? Theme.inesaPrimaryBlue : Theme.textPrimary
                                }

                                Rectangle {
                                    visible: !root.collapsed && index === root.activeIndex
                                    Layout.alignment: Qt.AlignVCenter
                                    Layout.preferredWidth: 6
                                    Layout.preferredHeight: 6
                                    radius: 3
                                    color: Theme.inesaPrimaryBlue
                                }

                                Item {
                                    Layout.fillWidth: root.collapsed
                                }
                            }

                            MouseArea {
                                id: menuMouseArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.activeIndex = index
                                    root.actionTriggered(modelData.actionId)
                                }

                                ToolTip.visible: root.collapsed && containsMouse
                                ToolTip.delay: 300
                                ToolTip.text: modelData.title
                            }
                        }
                    }
                }

                    Item {
                        width: root.width
                        height: 8
                    }
                }

                Rectangle {
                    id: statusSection
                    visible: !root.collapsed
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 126
                    color: "transparent"
                    border.width: 0

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        height: 1
                        color: Theme.borderColor
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.topMargin: 12
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        color: "#F6F8FB"
                        radius: 8
                        border.width: 1
                    border.color: Theme.borderColor
                        implicitHeight: 94

                        Column {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 8

                            Row {
                                spacing: 8
                                Rectangle {
                                    width: 8
                                    height: 8
                                    radius: 4
                                    color: "#22C55E"
                                    opacity: 1.0
                                    SequentialAnimation on opacity {
                                        running: true
                                        loops: Animation.Infinite
                                        NumberAnimation { to: 0.35; duration: 700 }
                                        NumberAnimation { to: 1.0; duration: 700 }
                                    }
                                }
                                Label {
                                    text: qsTr("系统运行正常")
                                    font.pixelSize: 12
                                    font.weight: Font.Medium
                                    color: Theme.textPrimary
                                }
                            }

                            RowLayout {
                                width: parent.width
                                Label {
                                    text: qsTr("在线设备")
                                    color: Theme.textSecondary
                                    font.pixelSize: 12
                                }
                                Item { Layout.fillWidth: true }
                                Label {
                                    text: root.onlineDevices + "/" + root.totalDevices
                                    color: "#22C55E"
                                    font.pixelSize: 12
                                    font.weight: Font.Medium
                                }
                            }

                            RowLayout {
                                width: parent.width
                                Label {
                                    text: qsTr("活动通道")
                                    color: Theme.textSecondary
                                    font.pixelSize: 12
                                }
                                Item { Layout.fillWidth: true }
                                Label {
                                    text: root.activeChannels + "/16"
                                    color: "#0EA5E9"
                                    font.pixelSize: 12
                                    font.weight: Font.Medium
                                }
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 48
            color: toggleMouse.containsMouse ? "#F3F6FA" : "transparent"
            border.width: 1
            border.color: Theme.borderColor

            SVG {
                anchors.centerIn: parent
                width: 20
                height: 20
                iconName: root.collapsed ? "chevronRight" : "chevronLeft"
                iconColor: Theme.textSecondary
                strokeWidth: 1.5
            }

            MouseArea {
                id: toggleMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.toggleRequested()
            }
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: Theme.borderColor
    }
}

