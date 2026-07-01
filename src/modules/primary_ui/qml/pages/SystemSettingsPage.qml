import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Bentchtop.Theme 1.0
import Bentchtop.Pages 1.0 as PlatformPages

Item {
    id: root
    anchors.fill: parent
    property bool showTitleBar: true

    readonly property string operatorDisplayName: userBackend.currentUser.length > 0
                                                   ? userBackend.currentUser
                                                   : qsTr("管理员")
    readonly property bool accessGranted: userBackend.hasFullAccess
                                          || userBackend.hasPermission("systemSettings", "systemConfig")
                                          || userBackend.hasPermission("systemSettings", "softwareUpgrade")

    Rectangle {
        anchors.fill: parent
        color: Theme.background
    }

    Column {
        anchors.fill: parent
        spacing: 0
        visible: root.accessGranted

        PlatformPages.ModulePageHeader {
            width: parent.width
            visible: root.showTitleBar
            iconSource: "qrc:/icons/system-settings/settings-24-white.svg"
            title: qsTr("系统设置")
            subtitle: qsTr("System Settings")
            operatorName: root.operatorDisplayName
        }

        RowLayout {
            width: parent.width
            height: parent.height - (root.showTitleBar ? Metrics.moduleHeaderHeight : 0)
            spacing: Metrics.sysSettingsMainGap

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.margins: Metrics.sysSettingsContentPadding

                RowLayout {
                    anchors.fill: parent
                    spacing: Metrics.sysSettingsMainGap

                    PlatformPages.SettingsCategoryList {
                        Layout.preferredWidth: Metrics.sysSettingsSidebarWidth
                        Layout.fillHeight: true
                    }

                    PlatformPages.SettingsContentPanel {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                    }
                }
            }
        }
    }

    PlatformPages.SettingsSaveToast {
        id: saveToast
        anchors.top: parent.top
        anchors.topMargin: (root.showTitleBar ? Metrics.moduleHeaderHeight : 0) + Metrics.spacingMd
        anchors.right: parent.right
        anchors.rightMargin: Metrics.spacingMd
        z: 10
    }

    Connections {
        target: systemSettingsBackend
        function onSaveSucceeded() {
            saveToast.show()
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: !root.accessGranted
        color: Theme.workspaceBackground

        Column {
            anchors.centerIn: parent
            spacing: Metrics.spacingMd

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("无权访问系统设置")
                color: Theme.textPrimary
                font.pixelSize: Typography.fontSizeTitle
                font.family: Typography.fontFamily
                font.weight: Font.Medium
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(parent.width, 420)
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: qsTr("当前账号不具备系统设置权限，请联系管理员。")
                color: Theme.textSecondary
                font.pixelSize: Typography.fontSizeSmall
                font.family: Typography.fontFamily
            }
        }
    }
}
