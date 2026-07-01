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

    readonly property bool accessGranted: userBackend.hasFullAccess || userBackend.canManageUsers
    property bool rolesViewLoaded: false

    Column {
        anchors.fill: parent
        spacing: 0
        visible: root.accessGranted

        PlatformPages.ModulePageHeader {
            width: parent.width
            visible: root.showTitleBar
            iconSource: "qrc:/icons/user-mgmt/users-24-white.svg"
            title: qsTr("用户管理")
            subtitle: qsTr("User Management")
            operatorName: root.operatorDisplayName
        }

        Item {
            width: parent.width
            height: parent.height - (root.showTitleBar ? Metrics.moduleHeaderHeight : 0)

            Column {
                anchors.fill: parent
                anchors.margins: Metrics.userMgmtContentPadding
                spacing: Metrics.spacingMd

                PlatformPages.UnderlineTabBar {
                    id: sectionTabBar
                    width: parent.width
                    tabs: [
                        {
                            label: qsTr("用户管理"),
                            iconSource: "qrc:/icons/user-mgmt/user-circle-gray.svg",
                            iconSourceActive: "qrc:/icons/user-mgmt/user-circle-accent.svg"
                        },
                        {
                            label: qsTr("角色管理"),
                            iconSource: "qrc:/icons/user-mgmt/shield-gray.svg",
                            iconSourceActive: "qrc:/icons/user-mgmt/shield-accent.svg"
                        }
                    ]

                    onTabActivated: function(index) {
                        if (index === 1)
                            root.rolesViewLoaded = true
                        if (index === 0 && userMgmtBackend.hasSelectedUser)
                            userMgmtBackend.selectUser(userMgmtBackend.selectedUserId)
                        else if (index === 1 && userMgmtBackend.hasSelectedRole)
                            userMgmtBackend.selectRole(userMgmtBackend.selectedRoleId)
                    }
                }

                StackLayout {
                    width: parent.width
                    height: parent.height - sectionTabBar.height - Metrics.spacingMd
                    currentIndex: sectionTabBar.currentIndex

                    Loader {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        active: root.accessGranted
                        asynchronous: false
                        sourceComponent: usersViewComponent
                    }

                    Loader {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        active: root.accessGranted && (root.rolesViewLoaded || sectionTabBar.currentIndex === 1)
                        asynchronous: false
                        sourceComponent: rolesViewComponent
                    }
                }
            }
        }
    }

    Component {
        id: usersViewComponent

        PlatformPages.UserMgmtUsersView {
            anchors.fill: parent
        }
    }

    Component {
        id: rolesViewComponent

        PlatformPages.UserMgmtRolesView {
            anchors.fill: parent
        }
    }

    Loader {
        id: newUserDialogLoader
        anchors.fill: parent
        active: false
        asynchronous: false
        sourceComponent: newUserDialogComponent
    }

    Loader {
        id: newRoleDialogLoader
        anchors.fill: parent
        active: false
        asynchronous: false
        sourceComponent: newRoleDialogComponent
    }

    Loader {
        id: resetPasswordDialogLoader
        anchors.fill: parent
        active: false
        asynchronous: false
        sourceComponent: resetPasswordDialogComponent
    }

    Loader {
        id: confirmDialogLoader
        anchors.fill: parent
        active: false
        asynchronous: false
        sourceComponent: confirmDialogComponent
    }

    Component {
        id: newUserDialogComponent

        PlatformPages.NewUserDialog {
            anchors.fill: parent
        }
    }

    Component {
        id: newRoleDialogComponent

        PlatformPages.NewRoleDialog {
            anchors.fill: parent
        }
    }

    Component {
        id: resetPasswordDialogComponent

        PlatformPages.ResetPasswordDialog {
            anchors.fill: parent
        }
    }

    Component {
        id: confirmDialogComponent

        PlatformPages.UserMgmtConfirmDialog {
            anchors.fill: parent
        }
    }

    Connections {
        target: userMgmtBackend
        function onCreateUserRequested() {
            if (newUserDialogLoader.status === Loader.Ready)
                return
            newUserDialogLoader.active = true
            Qt.callLater(function() {
                if (newUserDialogLoader.item)
                    newUserDialogLoader.item.openDialog()
            })
        }
        function onEditUserRequested(userId) {
            if (newUserDialogLoader.status === Loader.Ready)
                return
            newUserDialogLoader.active = true
            Qt.callLater(function() {
                if (newUserDialogLoader.item)
                    newUserDialogLoader.item.openEditDialog(userId)
            })
        }
        function onCreateRoleRequested() {
            if (newRoleDialogLoader.status === Loader.Ready)
                return
            newRoleDialogLoader.active = true
            Qt.callLater(function() {
                if (newRoleDialogLoader.item)
                    newRoleDialogLoader.item.openDialog()
            })
        }
        function onEditRoleRequested(roleId) {
            if (newRoleDialogLoader.status === Loader.Ready)
                return
            newRoleDialogLoader.active = true
            Qt.callLater(function() {
                if (newRoleDialogLoader.item)
                    newRoleDialogLoader.item.openEditDialog(roleId)
            })
        }
        function onResetPasswordRequested(userId) {
            if (resetPasswordDialogLoader.status === Loader.Ready)
                return
            resetPasswordDialogLoader.active = true
            Qt.callLater(function() {
                if (!resetPasswordDialogLoader.item)
                    return
                const details = userMgmtBackend.selectedUserDetails
                resetPasswordDialogLoader.item.openDialog(userId, details.username || "")
            })
        }
        function onConfirmActionRequested(action, targetId, targetLabel, message) {
            if (confirmDialogLoader.status === Loader.Ready)
                return
            confirmDialogLoader.active = true
            Qt.callLater(function() {
                if (confirmDialogLoader.item)
                    confirmDialogLoader.item.openDialog(action, targetId, targetLabel, message)
            })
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
                text: qsTr("无权访问用户管理")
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
                text: qsTr("当前账号不具备 systemSettings.userManagement 权限，请联系管理员。")
                color: Theme.textSecondary
                font.pixelSize: Typography.fontSizeSmall
                font.family: Typography.fontFamily
            }
        }
    }
}
