import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

Item {
    id: roleTabContent

    property Item dragRoot: parent
    property int selectedRowIndex: -1
    property var roleFunctionIds: []
    property bool isAdminRole: false
    property bool showAddRoleDialog: false
    property bool showEditRoleDialog: false
    property bool isEditRoleMode: false
    property int editRoleId: -1
    property string addRoleName: ""
    property string addRoleDesc: ""
    property var addRolePermissionGroups: []
    property bool showRoleMessage: false
    property string roleMessageText: ""
    property string addRoleError: ""

    RoleManagementData {
        id: roleData
    }

    readonly property int colRoleId: 100
    readonly property int colRoleName: 150
    readonly property int colSystemPreset: 120
    readonly property int colDescription: 200

    function loadRoles() { roleData.loadRoles() }

    function loadFunctions() { roleData.loadFunctions() }

    function loadRoleFunctions() {
        if (selectedRowIndex < 0 || selectedRowIndex >= roleData.roleList.length) {
            roleFunctionIds = []
            isAdminRole = false
            return
        }
        var row = roleData.roleList[selectedRowIndex]
        isAdminRole = (row.role_name || "") === "管理员"
        if (isAdminRole) {
            roleFunctionIds = []
            var list = roleData.functionList
            for (var i = 0; i < list.length; i++) {
                roleFunctionIds.push(list[i].func_id)
            }
        } else if (typeof databaseManager !== "undefined" && databaseManager) {
            var arr = databaseManager.listRoleFunctions(row.role_id)
            roleFunctionIds = []
            for (var j = 0; j < arr.length; j++) {
                roleFunctionIds.push(arr[j])
            }
        } else {
            roleFunctionIds = []
        }
    }

    function buildPermissionGroupsFromFunctions() {
        var list = roleData.functionList
        var byModule = {}
        for (var i = 0; i < list.length; i++) {
            var f = list[i]
            var mod = (f.module_name || "").trim() || "未分类"
            if (!byModule[mod]) byModule[mod] = []
            byModule[mod].push({ label: f.func_name || "", funcId: f.func_id, checked: false })
        }
        var result = []
        var gidx = 0
        for (var k in byModule) {
            var items = byModule[k]
            for (var j = 0; j < items.length; j++) items[j].groupIndex = gidx
            result.push({ name: k, groupIndex: gidx, items: items })
            gidx++
        }
        return result
    }

    function buildPermissionGroupsFromFunctionsWithChecked(roleId) {
        var list = roleData.functionList
        var checkedIds = []
        if (typeof databaseManager !== "undefined" && databaseManager && roleId > 0) {
            var arr = databaseManager.listRoleFunctions(roleId)
            for (var i = 0; i < arr.length; i++) checkedIds.push(arr[i])
        }
        var byModule = {}
        for (var i = 0; i < list.length; i++) {
            var f = list[i]
            var mod = (f.module_name || "").trim() || "未分类"
            if (!byModule[mod]) byModule[mod] = []
            var checked = checkedIds.indexOf(f.func_id) >= 0
            byModule[mod].push({ label: f.func_name || "", funcId: f.func_id, checked: checked })
        }
        var result = []
        var gidx = 0
        for (var k in byModule) {
            var items = byModule[k]
            for (var j = 0; j < items.length; j++) items[j].groupIndex = gidx
            result.push({ name: k, groupIndex: gidx, items: items })
            gidx++
        }
        return result
    }

    function openAddRoleDialog() {
        addRoleError = ""
        addRoleName = ""
        addRoleDesc = ""
        addRolePermissionGroups = buildPermissionGroupsFromFunctions()
        isEditRoleMode = false
        showEditRoleDialog = false
        showAddRoleDialog = true
        addRoleDialog.visible = true
        Qt.callLater(function() {
            if (!isEditRoleMode) {
                addRoleName = ""
                addRoleDesc = ""
            }
        })
    }

    function openEditRoleDialog() {
        if (selectedRowIndex < 0 || selectedRowIndex >= roleData.roleList.length) {
            roleMessageText = "请先选择需要编辑记录"
            showRoleMessage = true
            return
        }
        var row = roleData.roleList[selectedRowIndex]
        if (row.is_default === 1 || row.is_default === "1") {
            roleMessageText = "系统预设角色不可编辑"
            showRoleMessage = true
            return
        }
        editRoleId = row.role_id || -1
        addRoleName = row.role_name || ""
        addRoleDesc = row.description || ""
        addRolePermissionGroups = buildPermissionGroupsFromFunctionsWithChecked(editRoleId)
        isEditRoleMode = true
        showEditRoleDialog = true
        addRoleDialog.visible = true
    }

    function saveEditRole() {
        var name = (addRoleName || "").trim()
        if (!name) {
            addRoleError = "请输入角色名称"
            return
        }
        addRoleError = ""
        if (typeof databaseManager === "undefined" || !databaseManager) {
            addRoleError = "数据库未连接"
            return
        }
        var rd = { role_name: name, description: (addRoleDesc || "").trim() }
        if (!databaseManager.updateRole(editRoleId, rd)) {
            addRoleError = "保存失败，角色名称可能已存在"
            return
        }
        var funcIds = collectCheckedFuncIds()
        databaseManager.setRoleFunctions(editRoleId, funcIds)
        addRoleDialog.visible = false
        showEditRoleDialog = false
        isEditRoleMode = false
        loadRoles()
    }

    function collectCheckedFuncIds() {
        var ids = []
        for (var g = 0; g < addRolePermissionGroups.length; g++) {
            var grp = addRolePermissionGroups[g]
            for (var i = 0; i < (grp.items || []).length; i++) {
                if (grp.items[i].checked) ids.push(grp.items[i].funcId)
            }
        }
        return ids
    }

    function setPermissionChecked(groupIdx, itemIdx, checked) {
        if (groupIdx < 0 || groupIdx >= addRolePermissionGroups.length) return
        var grp = addRolePermissionGroups[groupIdx]
        if (!grp.items || itemIdx < 0 || itemIdx >= grp.items.length) return
        grp.items[itemIdx].checked = checked
        addRolePermissionGroups = addRolePermissionGroups.slice()
    }

    function saveAddRole() {
        var name = (addRoleName || "").trim()
        if (!name) {
            addRoleError = "请输入角色名称"
            return
        }
        addRoleError = ""
        if (typeof databaseManager === "undefined" || !databaseManager) {
            addRoleError = "数据库未连接"
            return
        }
        var rd = { role_name: name, description: (addRoleDesc || "").trim(), is_default: 0 }
        var roleId = databaseManager.createRole(rd)
        if (!roleId || roleId <= 0) {
            addRoleError = "保存失败，角色名称可能已存在"
            return
        }
        var funcIds = collectCheckedFuncIds()
        if (funcIds.length > 0) {
            databaseManager.setRoleFunctions(roleId, funcIds)
        }
        showAddRoleDialog = false
        addRoleDialog.visible = false
        loadRoles()
    }

    onSelectedRowIndexChanged: loadRoleFunctions()

    Component.onCompleted: {
        loadRoles()
        loadFunctions()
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

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingS
                    Item { Layout.fillWidth: true }
                    IconButton {
                        text: "编辑"
                        iconName: "pencil"
                        Layout.preferredHeight: 36
                        onClicked: openEditRoleDialog()
                    }
                    IconButton {
                        text: "新建角色"
                        iconName: "plus"
                        Layout.preferredHeight: 36
                        onClicked: openAddRoleDialog()
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: "transparent"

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
                                Text { Layout.preferredWidth: colRoleId; text: "角色ID"; font.pixelSize: Theme.fontSizeSmall; font.bold: true; color: Theme.textPrimary }
                                Text { Layout.preferredWidth: colRoleName; text: "角色名称"; font.pixelSize: Theme.fontSizeSmall; font.bold: true; color: Theme.textPrimary }
                                Text { Layout.preferredWidth: colSystemPreset; text: "系统预设"; font.pixelSize: Theme.fontSizeSmall; font.bold: true; color: Theme.textPrimary }
                                Text { Layout.fillWidth: true; text: "描述"; font.pixelSize: Theme.fontSizeSmall; font.bold: true; color: Theme.textPrimary }
                            }
                        }

                        ListView {
                            id: roleListView
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            model: roleData.roleList
                            currentIndex: roleTabContent.selectedRowIndex

                            delegate: Rectangle {
                                width: roleListView.width
                                height: 44
                                color: index === roleTabContent.selectedRowIndex ? "#E3F2FD" : (index % 2 === 0 ? Theme.surfaceColor : "#FAFAFA")
                                readonly property var row: modelData || {}
                                readonly property string systemPresetText: (row.is_default === 1 || row.is_default === "1") ? "系统预设" : "自定义"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 16
                                    anchors.rightMargin: 16
                                    spacing: 0
                                    Text { Layout.preferredWidth: roleTabContent.colRoleId; text: String(row.role_id || ""); font.pixelSize: Theme.fontSizeSmall; color: Theme.textPrimary }
                                    Text { Layout.preferredWidth: roleTabContent.colRoleName; text: row.role_name || ""; font.pixelSize: Theme.fontSizeSmall; color: Theme.textPrimary }
                                    Text { Layout.preferredWidth: roleTabContent.colSystemPreset; text: systemPresetText; font.pixelSize: Theme.fontSizeSmall; color: Theme.textPrimary }
                                    Text { Layout.fillWidth: true; text: row.description || ""; font.pixelSize: Theme.fontSizeSmall; color: Theme.textPrimary; elide: Text.ElideRight }
                                }
                                MouseArea { anchors.fill: parent; onClicked: roleTabContent.selectedRowIndex = index }
                            }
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
                title: "角色详情"
                basicData: (roleTabContent.selectedRowIndex >= 0
                            && roleTabContent.selectedRowIndex < roleData.roleList.length)
                           ? roleData.roleList[roleTabContent.selectedRowIndex]
                           : null
                permissionGroups: roleData.permissionGroups
                basicFields: [
                    { label: "角色名称: ", value: function(u) { return u ? (u.role_name || "") : "" } },
                    { label: "系统预设: ", value: function(u) { return u && (u.is_default === 1 || u.is_default === "1") ? "是" : "否" } },
                    { label: "描述: ", value: function(u) { return u ? (u.description || "") : "" } }
                ]
            }
        }
    }

    Popup {
        id: roleMessagePopup
        parent: dragRoot
        anchors.centerIn: parent
        width: 320
        height: 120
        modal: true
        dim: true
        visible: showRoleMessage
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        onVisibleChanged: if (!visible) roleMessageText = ""

        Rectangle {
            anchors.fill: parent
            color: Theme.surfaceColor
            radius: 4
            border.color: Theme.borderColor
            border.width: 1

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.spacingL
                spacing: Theme.spacingM

                Text {
                    Layout.fillWidth: true
                    text: roleMessageText
                    font.pixelSize: Theme.fontSizeBody
                    color: Theme.textPrimary
                    wrapMode: Text.WordWrap
                }
                RowLayout {
                    Layout.fillWidth: true
                    Item { Layout.fillWidth: true }
                    FigmaButton {
                        text: "确定"
                        Layout.preferredHeight: 36
                        onClicked: showRoleMessage = false
                    }
                }
            }
        }
    }

    DraggableDialogWindow {
        id: addRoleDialog
        parent: dragRoot
        visible: showAddRoleDialog || showEditRoleDialog
        title: isEditRoleMode ? "编辑角色" : "新建角色"
        dialogWidth: Math.min(720, roleTabContent.width * 0.9)
        dialogHeight: Math.min(520, roleTabContent.height * 0.85)
        lockBackground: false
        showMask: false
        closeOnConfirm: false
        confirmButtonText: "保存"
        cancelButtonText: "取消"

        onConfirmed: if (isEditRoleMode) saveEditRole(); else saveAddRole()
        onCancelled: {
            showAddRoleDialog = false
            showEditRoleDialog = false
            isEditRoleMode = false
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: Theme.spacingM

            Text {
                visible: addRoleError !== ""
                text: addRoleError
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.errorColor
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Theme.spacingL

                ColumnLayout {
                    Layout.preferredWidth: 240
                    Layout.fillHeight: true
                    spacing: Theme.spacingM

                    FormTextField {
                        id: addRoleNameField
                        label: "角色名称"
                        text: addRoleName
                        placeholderText: "请输入角色名称"
                    }
                    Binding {
                        target: roleTabContent
                        property: "addRoleName"
                        value: addRoleNameField.text
                        when: showAddRoleDialog || showEditRoleDialog
                    }

                    Text {
                        text: "描述"
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.textPrimary
                    }
                    TextArea {
                        id: addRoleDescField
                        Layout.fillWidth: true
                        Layout.minimumHeight: 80
                        Layout.fillHeight: true
                        text: addRoleDesc
                        placeholderText: "请输入描述"
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.inputTextColor
                        placeholderTextColor: Theme.inputPlaceholderTextColor
                        wrapMode: TextArea.Wrap
                    }
                    Binding {
                        target: roleTabContent
                        property: "addRoleDesc"
                        value: addRoleDescField.text
                        when: showAddRoleDialog || showEditRoleDialog
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Theme.spacingS

                    Text {
                        text: "权限模块"
                        font.pixelSize: Theme.fontSizeBody
                        font.bold: true
                        color: Theme.textPrimary
                    }

                    ScrollView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumHeight: 200
                        clip: true
                        background: Rectangle { color: "transparent"; border.width: 0 }

                        ColumnLayout {
                            width: Math.max(200, addRoleDialog.dialogWidth - 280)
                            spacing: Theme.spacingM

                            Repeater {
                                model: addRolePermissionGroups
                                delegate: Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: (modelData.items ? modelData.items.length : 0) * 28 + 44
                                    color: Theme.surfaceColor
                                    radius: 4
                                    border.color: Theme.borderColor
                                    border.width: 1

                                    Column {
                                        anchors.fill: parent
                                        anchors.margins: Theme.spacingM
                                        spacing: Theme.spacingS

                                        Text {
                                            text: modelData.name
                                            font.pixelSize: Theme.fontSizeSmall
                                            font.bold: true
                                            color: Theme.textPrimary
                                        }
                                        Repeater {
                                            model: modelData.items
                                            delegate: FigmaCheckBox {
                                                text: modelData.label
                                                checked: modelData.checked
                                                font.pixelSize: Theme.fontSizeSmall
                                                onCheckedChanged: setPermissionChecked(modelData.groupIndex, index, checked)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
