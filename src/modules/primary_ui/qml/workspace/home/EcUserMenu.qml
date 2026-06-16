import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0
import Ms.PrimaryUI 1.0

Rectangle {
    id: root

    property string userName: qsTr("张研究员")
    property string userRole: qsTr("系统管理员")

    signal profileClicked()
    signal accountSettingsClicked()
    signal permissionsClicked()
    signal operationLogsClicked()
    signal logoutClicked()
    signal closeRequested()

    width: 256
    radius: 8
    color: "#FFFFFF"
    border.width: 1
    border.color: "#E5E7EB"
    implicitHeight: menuColumn.implicitHeight

    ColumnLayout {
        id: menuColumn
        anchors.fill: parent
        spacing: 0

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 108
            color: "#F8FAFC"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 12

                Rectangle {
                    Layout.preferredWidth: 48
                    Layout.preferredHeight: 48
                    radius: 24
                    color: Theme.inesaPrimaryBlue

                    SVG {
                        anchors.centerIn: parent
                        width: 24
                        height: 24
                        iconName: "user"
                        iconColor: "#FFFFFF"
                    }
                }

                Column {
                    Layout.fillWidth: true
                    spacing: 4

                    Label {
                        text: root.userName
                        color: "#0F172A"
                        font.pixelSize: 15
                        font.weight: Font.Medium
                    }
                    Label {
                        text: root.userRole
                        color: "#64748B"
                        font.pixelSize: 13
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: "#E5E7EB"
        }

        EcUserMenuRow {
            Layout.fillWidth: true
            iconName: "user"
            labelText: qsTr("个人资料")
            onTriggered: {
                root.closeRequested()
                root.profileClicked()
            }
        }

        EcUserMenuRow {
            Layout.fillWidth: true
            iconName: "settings"
            labelText: qsTr("账户设置")
            onTriggered: {
                root.closeRequested()
                root.accountSettingsClicked()
            }
        }

        EcUserMenuRow {
            Layout.fillWidth: true
            iconName: "shield"
            labelText: qsTr("权限管理")
            onTriggered: {
                root.closeRequested()
                root.permissionsClicked()
            }
        }

        EcUserMenuRow {
            Layout.fillWidth: true
            iconName: "fileText"
            labelText: qsTr("操作日志")
            onTriggered: {
                root.closeRequested()
                root.operationLogsClicked()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: "#E5E7EB"
        }

        EcUserMenuRow {
            Layout.fillWidth: true
            iconName: "logout"
            iconColor: "#EF4444"
            labelText: qsTr("退出登录")
            labelColor: "#EF4444"
            labelBold: true
            hoverColor: "#FEF2F2"
            normalColor: "#FFFFFF"
            onTriggered: {
                root.closeRequested()
                root.logoutClicked()
            }
        }
    }
}
