import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

Rectangle {
    id: userManagementView
    color: Theme.surfaceColor

    property Item dragRoot: parent

    readonly property color tabSelectedColor: "#1565C0"
    readonly property color tabUnselectedColor: "#7B7B7B"
    readonly property color tabSelectedBg: "#F4F8FC"
    readonly property color tabUnselectedBg: "#E8E8E8"

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.spacingXL
        spacing: 0

        Row {
            Layout.fillWidth: true
            Layout.bottomMargin: Theme.spacingM
            spacing: 0

            Repeater {
                model: [
                    { key: "user", icon: "userCircle", text: "用户管理" },
                    { key: "role", icon: "shield", text: "角色管理" }
                ]

                delegate: Item {
                    width: 140
                    height: 44
                    readonly property bool selected: tabStack.currentIndex === index

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 2
                        radius: 4
                        color: selected ? tabSelectedBg : tabUnselectedBg

                        Row {
                            anchors.centerIn: parent
                            spacing: 8
                            SVG {
                                width: 20
                                height: 20
                                iconName: modelData.icon
                                iconColor: selected ? tabSelectedColor : tabUnselectedColor
                            }
                            Text {
                                text: modelData.text
                                font.pixelSize: Theme.fontSizeBody
                                font.bold: selected
                                color: selected ? tabSelectedColor : tabUnselectedColor
                            }
                        }

                        Rectangle {
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                            anchors.right: parent.right
                            height: 3
                            radius: 1
                            color: tabSelectedColor
                            visible: selected
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: tabStack.currentIndex = index
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            Layout.bottomMargin: Theme.spacingS
            text: "用户权限服务入口：账户、角色与授权能力集中管理"
            font.pixelSize: Theme.fontSizeCaption
            color: Theme.textSecondary
            wrapMode: Text.WordWrap
        }

        StackLayout {
            id: tabStack
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: 0

            UserManagementTabContent {
                Layout.fillWidth: true
                Layout.fillHeight: true
                dragRoot: userManagementView.dragRoot
                visible: tabStack.currentIndex === 0
            }

            RoleManagementTabContent {
                Layout.fillWidth: true
                Layout.fillHeight: true
                dragRoot: userManagementView.dragRoot
                visible: tabStack.currentIndex === 1
            }
        }
    }
}
