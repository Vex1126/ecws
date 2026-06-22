import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

Item {
    id: userTabContent

    property Item dragRoot: parent
    property int selectedUserIndex: 0
    property bool showAddUserDialog: false

    property string addUserUsername: ""
    property string addUserName: ""
    property string addUserPassword: ""
    property string addUserConfirmPassword: ""
    property int addUserRoleIndex: 0
    property string addUserDepartment: ""
    property string addUserEmail: ""
    property string addUserPhone: ""
    property string addUserError: ""
    property string operationMessage: ""
    property var addUserRoleList: []
    property bool isEditUserMode: false
    property int editingUserUid: 0

    UserManagementData {
        id: userData
    }

    Component.onCompleted: {
        userData.loadUsers()
        if (typeof databaseManager !== "undefined" && databaseManager)
            addUserRoleList = databaseManager.listRoles(false) || []
    }

    readonly property int totalUsers: userData.userList.count
    readonly property int enabledCount: {
        var c = 0
        for (var i = 0; i < userData.userList.count; i++) {
            if (userData.userList.get(i).status === "启用") c++
        }
        return c
    }
    readonly property int disabledCount: totalUsers - enabledCount

    readonly property real colUsernamePct: 0.18
    readonly property real colNamePct: 0.18
    readonly property real colRolePct: 0.15
    readonly property real colDepartmentPct: 0.15
    readonly property real colStatusPct: 0.12
    readonly property real colOperationPct: 0.22

    function openAddUserDialog() {
        isEditUserMode = false
        editingUserUid = 0
        addUserUsername = ""
        addUserName = ""
        addUserPassword = ""
        addUserConfirmPassword = ""
        addUserRoleIndex = 0
        addUserDepartment = ""
        addUserEmail = ""
        addUserPhone = ""
        addUserError = ""
        if (typeof databaseManager !== "undefined" && databaseManager)
            addUserRoleList = databaseManager.listRoles(false) || []
        showAddUserDialog = true
        addUserDialog.visible = true
    }

    function openEditUserDialog(index) {
        if (index < 0 || index >= userData.userList.count) return
        var row = userData.userList.get(index)
        isEditUserMode = true
        editingUserUid = row.user_uid || 0
        addUserUsername = row.username || ""
        addUserName = row.name || ""
        addUserPassword = ""
        addUserConfirmPassword = ""
        addUserDepartment = row.department || ""
        addUserEmail = row.email || ""
        addUserPhone = row.phone || ""
        addUserError = ""
        if (typeof databaseManager !== "undefined" && databaseManager)
            addUserRoleList = databaseManager.listRoles(false) || []
        addUserRoleIndex = 0
        if (typeof databaseManager !== "undefined" && databaseManager && editingUserUid > 0) {
            var ur = databaseManager.listUserRoles(editingUserUid) || []
            if (ur.length > 0) {
                var rid = ur[0].role_id
                for (var ri = 0; ri < addUserRoleList.length; ri++) {
                    if (addUserRoleList[ri].role_id === rid) {
                        addUserRoleIndex = ri
                        break
                    }
                }
            }
        }
        showAddUserDialog = true
        addUserDialog.visible = true
    }

    function openUserDetail(index) {
        if (index < 0 || index >= userData.userList.count) return
        selectedUserIndex = index
    }

    function requestResetPassword(index) {
        operationMessage = ""
        if (index < 0 || index >= userData.userList.count) return
        var row = userData.userList.get(index)
        if (typeof databaseManager === "undefined" || !databaseManager) {
            operationMessage = "数据库未连接"
            return
        }
        if (!databaseManager.currentUserHasFunction("nav.user")) {
            operationMessage = "无用户管理权限"
            return
        }
        if (databaseManager.adminResetUserPassword(row.user_uid)) {
            operationMessage = "用户 " + (row.username || "") + " 已重置为系统默认初始密码，下次登录须修改"
        } else {
            operationMessage = "重置失败"
        }
    }

    function requestDeleteUser(index) {
        if (index < 0 || index >= userData.userList.count) return
        var row = userData.userList.get(index)
        if ((row.username || "") === "admin") {
            addUserError = "系统管理员 admin 不允许删除"
            return
        }
        if (typeof databaseManager !== "undefined" && databaseManager && row.user_uid) {
            if (databaseManager.softDeleteUser(row.user_uid)) {
                userData.loadUsers()
            }
        } else {
            userData.userList.remove(index)
        }
    }

    function saveUser() {
        if (isEditUserMode)
            saveEditUser()
        else
            saveNewUser()
    }

    function saveNewUser() {
        var username = (addUserUsername || "").trim()
        var name = (addUserName || "").trim()
        var pwd = addUserPassword || ""
        var confirmPwd = addUserConfirmPassword || ""
        if (!username) {
            addUserError = "请输入用户名"
            return
        }
        if (!name) {
            addUserError = "请输入姓名"
            return
        }
        if (!pwd) {
            addUserError = "请输入密码"
            return
        }
        if (pwd !== confirmPwd) {
            addUserError = "两次输入的密码不一致"
            return
        }
        if (typeof databaseManager === "undefined" || !databaseManager) {
            addUserError = "数据库未连接"
            return
        }
        addUserError = ""
        var roleItem = addUserRoleList.length > 0 && addUserRoleIndex >= 0 && addUserRoleIndex < addUserRoleList.length
            ? addUserRoleList[addUserRoleIndex] : (addUserRoleList[0] || {})
        var roleId = roleItem.role_id !== undefined ? roleItem.role_id : 0
        if (roleId <= 0) {
            addUserError = "请选择角色"
            return
        }

        var userId = "USER-" + Date.now()
        var userDataMap = {
            user_id: userId,
            username: username,
            full_name: name,
            password_hash: pwd,
            department: (addUserDepartment || "").trim(),
            expiry_date: null,
            status: "enabled",
            remark: "",
            creator: "system",
            modifier: "system",
            must_change_password: 1
        }
        var newUid = databaseManager.createUser(userDataMap)
        if (!newUid || newUid <= 0) {
            addUserError = "保存失败，用户名或用户ID可能已存在"
            return
        }
        databaseManager.addUserRole(newUid, roleId)

        userData.loadUsers()
        addUserDialog.visible = false
        showAddUserDialog = false
    }

    function saveEditUser() {
        var username = (addUserUsername || "").trim()
        var name = (addUserName || "").trim()
        var pwd = addUserPassword || ""
        var confirmPwd = addUserConfirmPassword || ""
        if (!username) {
            addUserError = "请输入用户名"
            return
        }
        if (!name) {
            addUserError = "请输入姓名"
            return
        }
        if (pwd.length > 0 || confirmPwd.length > 0) {
            if (pwd !== confirmPwd) {
                addUserError = "两次输入的密码不一致"
                return
            }
        }
        if (typeof databaseManager === "undefined" || !databaseManager) {
            addUserError = "数据库未连接"
            return
        }
        var full = databaseManager.getUserById(editingUserUid)
        if (!full || full.user_uid === undefined || full.user_uid <= 0) {
            addUserError = "用户不存在"
            return
        }
        var roleItem = addUserRoleList.length > 0 && addUserRoleIndex >= 0 && addUserRoleIndex < addUserRoleList.length
            ? addUserRoleList[addUserRoleIndex] : (addUserRoleList[0] || {})
        var roleId = roleItem.role_id !== undefined ? roleItem.role_id : 0
        if (roleId <= 0) {
            addUserError = "请选择角色"
            return
        }
        addUserError = ""
        var map = {
            user_id: full.user_id,
            username: username,
            full_name: name,
            department: (addUserDepartment || "").trim(),
            expiry_date: full.expiry_date,
            status: full.status || "enabled",
            remark: full.remark || "",
            modifier: "system"
        }
        if (pwd.length > 0)
            map.password_hash = pwd
        if (!databaseManager.updateUser(editingUserUid, map)) {
            addUserError = "保存失败"
            return
        }
        databaseManager.replaceUserRoles(editingUserUid, [roleId])
        userData.loadUsers()
        addUserDialog.visible = false
        showAddUserDialog = false
        isEditUserMode = false
        editingUserUid = 0
    }

    RowLayout {
        anchors.fill: parent
        spacing: 5

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 700
            color: Theme.surfaceColor

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.spacingM
                spacing: Theme.spacingM

                Text {
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: userTabContent.operationMessage
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.errorColor
                    wrapMode: Text.WordWrap
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingS
                    Text {
                        text: "用户列表"
                        font.pixelSize: Theme.fontSizeH3
                        font.bold: true
                        color: Theme.textPrimary
                    }
                    Item { Layout.fillWidth: true }
                    IconButton {
                        text: "新建用户"
                        iconName: "plus"
                        Layout.preferredHeight: 36
                        onClicked: openAddUserDialog()
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingS
                    FigmaTextField {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 36
                        placeholderText: "搜索用户名、姓名或邮箱..."
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.inputTextColor
                        placeholderTextColor: Theme.inputPlaceholderTextColor
                        leftPadding: 36
                        topPadding: 8
                        bottomPadding: 8
                        verticalAlignment: Text.AlignVCenter
                        background: Rectangle {
                            color: Theme.surfaceColor
                            radius: 4
                            border.color: Theme.borderColor
                            border.width: 1
                            SVG {
                                x: 10
                                anchors.verticalCenter: parent.verticalCenter
                                width: 18
                                height: 18
                                iconName: "search"
                                iconColor: Theme.textSecondary
                            }
                        }
                    }
                    FigmaComboBox {
                        Layout.preferredWidth: 120
                        Layout.preferredHeight: 36
                        model: ["全部角色"]
                        font.pixelSize: Theme.fontSizeSmall
                        palette: Palette {
                            text: Theme.inputTextColor
                            windowText: Theme.inputTextColor
                            placeholderText: Theme.inputPlaceholderTextColor
                        }
                    }
                    FigmaComboBox {
                        Layout.preferredWidth: 120
                        Layout.preferredHeight: 36
                        model: ["全部状态"]
                        font.pixelSize: Theme.fontSizeSmall
                        palette: Palette {
                            text: Theme.inputTextColor
                            windowText: Theme.inputTextColor
                            placeholderText: Theme.inputPlaceholderTextColor
                        }
                    }
                }

                Rectangle {
                    id: userTableContainer
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: "transparent"
                    readonly property real rowWidth: Math.max(0, userTableContainer.width - 32)

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 0

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 40
                            color: "#F5F7FA"
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 16
                                anchors.rightMargin: 16
                                spacing: 0
                                Text { Layout.preferredWidth: userTableContainer.rowWidth * userTabContent.colUsernamePct; Layout.alignment: Qt.AlignVCenter; text: "用户名"; font.pixelSize: Theme.fontSizeSmall; font.bold: true; color: Theme.textPrimary }
                                Text { Layout.preferredWidth: userTableContainer.rowWidth * userTabContent.colNamePct; Layout.alignment: Qt.AlignVCenter; text: "姓名"; font.pixelSize: Theme.fontSizeSmall; font.bold: true; color: Theme.textPrimary }
                                Text { Layout.preferredWidth: userTableContainer.rowWidth * userTabContent.colRolePct; Layout.alignment: Qt.AlignVCenter | Qt.AlignHCenter; horizontalAlignment: Text.AlignHCenter; text: "角色"; font.pixelSize: Theme.fontSizeSmall; font.bold: true; color: Theme.textPrimary }
                                Text { Layout.preferredWidth: userTableContainer.rowWidth * userTabContent.colDepartmentPct; Layout.alignment: Qt.AlignVCenter; text: "部门"; font.pixelSize: Theme.fontSizeSmall; font.bold: true; color: Theme.textPrimary }
                                Text { Layout.preferredWidth: userTableContainer.rowWidth * userTabContent.colStatusPct; Layout.alignment: Qt.AlignVCenter | Qt.AlignHCenter; horizontalAlignment: Text.AlignHCenter; text: "状态"; font.pixelSize: Theme.fontSizeSmall; font.bold: true; color: Theme.textPrimary }
                                Text { Layout.preferredWidth: userTableContainer.rowWidth * userTabContent.colOperationPct; Layout.alignment: Qt.AlignVCenter | Qt.AlignRight; horizontalAlignment: Text.AlignRight; text: "操作"; font.pixelSize: Theme.fontSizeSmall; font.bold: true; color: Theme.textPrimary }
                            }
                        }

                        ListView {
                            id: userListView
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            model: userData.userList
                            currentIndex: userTabContent.selectedUserIndex

                            delegate: Rectangle {
                                width: userListView.width
                                height: 44
                                color: index === userTabContent.selectedUserIndex ? "#E3F2FD" : (index % 2 === 0 ? Theme.surfaceColor : "#FAFAFA")

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 16
                                    anchors.rightMargin: 16
                                    spacing: 0

                                    Text {
                                        Layout.preferredWidth: userTableContainer.rowWidth * userTabContent.colUsernamePct
                                        Layout.alignment: Qt.AlignVCenter
                                        text: model.username
                                        font.pixelSize: Theme.fontSizeSmall
                                        color: Theme.textPrimary
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        Layout.preferredWidth: userTableContainer.rowWidth * userTabContent.colNamePct
                                        Layout.alignment: Qt.AlignVCenter
                                        text: model.name
                                        font.pixelSize: Theme.fontSizeSmall
                                        color: Theme.textPrimary
                                        elide: Text.ElideRight
                                    }
                                    Rectangle {
                                        Layout.preferredWidth: userTableContainer.rowWidth * userTabContent.colRolePct
                                        Layout.preferredHeight: 22
                                        Layout.alignment: Qt.AlignVCenter
                                        radius: 11
                                        color: model.role === "管理员" ? "#FFEBEE" : (model.role === "分析员" ? "#E3F2FD" : (model.role === "操作员" ? "#E8F5E9" : "#F5F5F5"))
                                        Text {
                                            anchors.centerIn: parent
                                            text: model.role
                                            font.pixelSize: Theme.fontSizeCaption
                                            color: model.role === "管理员" ? Theme.errorColor : (model.role === "分析员" ? "#2196F3" : (model.role === "操作员" ? Theme.successColor : "#9E9E9E"))
                                        }
                                    }
                                    Text {
                                        Layout.preferredWidth: userTableContainer.rowWidth * userTabContent.colDepartmentPct
                                        Layout.alignment: Qt.AlignVCenter
                                        text: model.department
                                        font.pixelSize: Theme.fontSizeSmall
                                        color: Theme.textPrimary
                                        elide: Text.ElideRight
                                    }
                                    Rectangle {
                                        Layout.preferredWidth: userTableContainer.rowWidth * userTabContent.colStatusPct
                                        Layout.preferredHeight: 22
                                        Layout.alignment: Qt.AlignVCenter
                                        radius: 11
                                        color: model.status === "启用" ? "#E8F5E9" : "#F5F5F5"
                                        Text {
                                            anchors.centerIn: parent
                                            text: model.status
                                            font.pixelSize: Theme.fontSizeCaption
                                            color: model.status === "启用" ? Theme.successColor : "#9E9E9E"
                                        }
                                    }
                                    RowLayout {
                                        Layout.preferredWidth: userTableContainer.rowWidth * userTabContent.colOperationPct
                                        Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                                        spacing: 8
                                        Item { Layout.fillWidth: true }
                                        Text {
                                            visible: typeof databaseManager !== "undefined" && databaseManager && databaseManager.currentUserHasFunction("nav.user")
                                            text: "重置密码"
                                            font.pixelSize: Theme.fontSizeCaption
                                            color: "#1565C0"
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: requestResetPassword(index)
                                            }
                                        }
                                        SVG {
                                            width: 18
                                            height: 18
                                            iconName: "pencil"
                                            iconColor: "#1565C0"
                                            MouseArea {
                                                anchors.fill: parent
                                                onClicked: openEditUserDialog(index)
                                            }
                                        }
                                        SVG {
                                            width: 18
                                            height: 18
                                            iconName: "eye"
                                            iconColor: "#1565C0"
                                            MouseArea {
                                                anchors.fill: parent
                                                onClicked: openUserDetail(index)
                                            }
                                        }
                                        SVG {
                                            width: 18
                                            height: 18
                                            iconName: "trash"
                                            iconColor: "#1565C0"
                                            MouseArea {
                                                anchors.fill: parent
                                                onClicked: requestDeleteUser(index)
                                            }
                                        }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    propagateComposedEvents: true
                                    onClicked: function(mouse) {
                                        userTabContent.selectedUserIndex = index
                                        mouse.accepted = false
                                    }
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 28
                            Layout.leftMargin: 16
                            verticalAlignment: Text.AlignVCenter
                            text: "共" + userTabContent.totalUsers + "个用户 启用:" + userTabContent.enabledCount + " 禁用:" + userTabContent.disabledCount
                            font.pixelSize: Theme.fontSizeCaption
                            color: Theme.textSecondary
                        }
                    }
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 300

            DetailPanel {
                anchors.fill: parent
                showPermissionFooter: false
                basicData: (userTabContent.selectedUserIndex >= 0
                            && userTabContent.selectedUserIndex < userData.userList.count)
                           ? userData.userList.get(userTabContent.selectedUserIndex)
                           : null
                permissionGroups: {
                    var ix = userTabContent.selectedUserIndex
                    if (ix < 0 || ix >= userData.userList.count)
                        return []
                    if (typeof databaseManager === "undefined" || !databaseManager)
                        return []
                    var row = userData.userList.get(ix)
                    if (!row || !row.user_uid)
                        return []
                    return databaseManager.listPermissionGroupsForUser(row.user_uid) || []
                }
            }
        }
    }

    DraggableDialogWindow {
        id: addUserDialog
        parent: dragRoot
        visible: showAddUserDialog
        title: userTabContent.isEditUserMode ? "编辑用户" : "新建用户"
        dialogWidth: 600
        dialogHeight: 480
        lockBackground: false
        showMask: false
        closeOnConfirm: false
        confirmButtonText: userTabContent.isEditUserMode ? "保存" : "确定创建"
        cancelButtonText: "取消"

        onConfirmed: userTabContent.saveUser()
        onCancelled: {
            showAddUserDialog = false
            userTabContent.isEditUserMode = false
            userTabContent.editingUserUid = 0
        }

        ScrollView {
            id: addUserScrollView
            anchors.fill: parent
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            property int contentPadding: 4
            contentWidth: formLayout.width + contentPadding * 2
            contentHeight: formLayout.height
            background: Rectangle { color: "transparent"; border.width: 0 }

            GridLayout {
                id: formLayout
                x: addUserScrollView.contentPadding
                width: addUserDialog.dialogWidth - 2 - addUserDialog.contentMargin * 2 - addUserScrollView.contentPadding * 2
                columns: 2
                columnSpacing: Theme.spacingL
                rowSpacing: Theme.spacingM

                Text {
                    Layout.columnSpan: 2
                    text: addUserError
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.errorColor
                    visible: addUserError !== ""
                }

                FormTextField {
                    id: addUserUsernameField
                    label: "用户名"
                    required: true
                    readOnly: userTabContent.isEditUserMode
                    text: addUserUsername
                    placeholderText: "请输入用户名"
                    Layout.fillWidth: true
                    Layout.preferredWidth: (formLayout.width - formLayout.columnSpacing) / 2
                }
                FormTextField {
                    id: addUserNameField
                    label: "姓名"
                    required: true
                    text: addUserName
                    placeholderText: "请输入姓名"
                    Layout.fillWidth: true
                    Layout.preferredWidth: (formLayout.width - formLayout.columnSpacing) / 2
                }
                FormTextField {
                    id: addUserPasswordField
                    label: "密码"
                    required: !userTabContent.isEditUserMode
                    text: addUserPassword
                    placeholderText: userTabContent.isEditUserMode ? "留空表示不修改密码" : "请输入密码"
                    Layout.fillWidth: true
                    Layout.preferredWidth: (formLayout.width - formLayout.columnSpacing) / 2
                }
                FormTextField {
                    id: addUserConfirmPasswordField
                    label: "确认密码"
                    required: !userTabContent.isEditUserMode
                    text: addUserConfirmPassword
                    placeholderText: userTabContent.isEditUserMode ? "留空表示不修改密码" : "请再次输入密码"
                    Layout.fillWidth: true
                    Layout.preferredWidth: (formLayout.width - formLayout.columnSpacing) / 2
                }
                FormComboBox {
                    label: "角色"
                    required: true
                    model: addUserRoleList
                    textRole: "role_name"
                    currentIndex: addUserRoleIndex
                    Layout.fillWidth: true
                    Layout.preferredWidth: (formLayout.width - formLayout.columnSpacing) / 2
                    onActivated: function(idx) { addUserRoleIndex = idx }
                }
                FormTextField {
                    id: addUserDepartmentField
                    label: "部门"
                    text: addUserDepartment
                    placeholderText: "请输入部门"
                    Layout.fillWidth: true
                    Layout.preferredWidth: (formLayout.width - formLayout.columnSpacing) / 2
                }
                FormTextField {
                    id: addUserEmailField
                    label: "邮箱"
                    text: addUserEmail
                    placeholderText: "请输入邮箱"
                    Layout.fillWidth: true
                    Layout.columnSpan: 2
                }
                FormTextField {
                    id: addUserPhoneField
                    label: "电话"
                    text: addUserPhone
                    placeholderText: "请输入电话号码"
                    Layout.fillWidth: true
                    Layout.columnSpan: 2
                }
            }
        }

        Binding { target: userTabContent; property: "addUserUsername"; value: addUserUsernameField.text; when: showAddUserDialog }
        Binding { target: userTabContent; property: "addUserName"; value: addUserNameField.text; when: showAddUserDialog }
        Binding { target: userTabContent; property: "addUserPassword"; value: addUserPasswordField.text; when: showAddUserDialog }
        Binding { target: userTabContent; property: "addUserConfirmPassword"; value: addUserConfirmPasswordField.text; when: showAddUserDialog }
        Binding { target: userTabContent; property: "addUserDepartment"; value: addUserDepartmentField.text; when: showAddUserDialog }
        Binding { target: userTabContent; property: "addUserEmail"; value: addUserEmailField.text; when: showAddUserDialog }
        Binding { target: userTabContent; property: "addUserPhone"; value: addUserPhoneField.text; when: showAddUserDialog }
    }
}
