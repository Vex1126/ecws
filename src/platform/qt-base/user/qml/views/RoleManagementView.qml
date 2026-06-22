import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0 as Bench

Rectangle {
    id: roleManagementView
    color: Theme.surfaceColor

    property int selectedRowIndex: -1

    readonly property int colRoleId: 100
    readonly property int colRoleName: 150
    readonly property int colSystemPreset: 120
    readonly property int colDescription: 200

    property var roleList: []
    property var functionList: []
    property var treeFlattened: []
    property var expandedIds: ({})
    property var roleFunctionIds: []
    property bool isAdminRole: false

    function loadRoles() {
        if (typeof databaseManager !== "undefined" && databaseManager) {
            roleList = databaseManager.listRoles(false) || []
        } else {
            roleList = []
        }
    }

    function loadFunctions() {
        if (typeof databaseManager !== "undefined" && databaseManager) {
            functionList = databaseManager.listFunctions(-1, "", false) || []
        } else {
            functionList = []
        }
        buildTree()
    }

    function buildTree() {
        var list = functionList
        if (list.length === 0) {
            treeFlattened = []
            return
        }
        var byId = {}
        for (var i = 0; i < list.length; i++) {
            var item = list[i]
            byId[item.func_id] = { data: item, children: [] }
        }
        var roots = []
        for (var i = 0; i < list.length; i++) {
            var item = list[i]
            var pid = item.parent_id || 0
            var node = byId[item.func_id]
            if (pid === 0 || !byId[pid]) {
                roots.push(node)
            } else {
                byId[pid].children.push(node)
            }
        }
        var result = []
        function walk(nodes, depth) {
            for (var j = 0; j < nodes.length; j++) {
                var n = nodes[j]
                var id = n.data.func_id
                var hasChildren = n.children.length > 0
                var expanded = expandedIds[id] !== undefined ? expandedIds[id] : true
                result.push({ node: n.data, depth: depth, hasChildren: hasChildren, expanded: expanded })
                if (hasChildren && expanded) {
                    walk(n.children, depth + 1)
                }
            }
        }
        walk(roots, 0)
        treeFlattened = result
    }

    function toggleExpand(funcId) {
        var o = {}
        for (var k in expandedIds) o[k] = expandedIds[k]
        o[funcId] = !o[funcId]
        expandedIds = o
        buildTree()
    }

    function loadRoleFunctions() {
        if (selectedRowIndex < 0 || selectedRowIndex >= roleList.length) {
            roleFunctionIds = []
            isAdminRole = false
            return
        }
        var row = roleList[selectedRowIndex]
        isAdminRole = (row.role_name || "") === "管理员"
        if (isAdminRole) {
            roleFunctionIds = []
            for (var i = 0; i < functionList.length; i++) {
                roleFunctionIds.push(functionList[i].func_id)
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

    function hasFunction(funcId) {
        if (isAdminRole) return true
        return roleFunctionIds.indexOf(funcId) >= 0
    }

    function toggleFunction(funcId) {
        if (isAdminRole) return
        var idx = roleFunctionIds.indexOf(funcId)
        if (idx >= 0) {
            roleFunctionIds.splice(idx, 1)
        } else {
            roleFunctionIds.push(funcId)
        }
        roleFunctionIds = roleFunctionIds.slice()
    }

    function saveRoleFunctions() {
        if (selectedRowIndex < 0 || selectedRowIndex >= roleList.length) return
        if (typeof databaseManager === "undefined" || !databaseManager) return
        if (isAdminRole) return
        var row = roleList[selectedRowIndex]
        var arr = []
        for (var i = 0; i < roleFunctionIds.length; i++) {
            arr.push(roleFunctionIds[i])
        }
        if (databaseManager.setRoleFunctions(row.role_id, arr)) {
            loadRoleFunctions()
        }
    }

    function showAddRoleDialog() {
        addRoleDialog.roleName = ""
        addRoleDialog.description = ""
        addRoleDialog.open()
    }

    function saveNewRole() {
        var name = addRoleDialog.roleName.trim()
        if (!name) return
        if (typeof databaseManager === "undefined" || !databaseManager) {
            addRoleDialog.errorMessage = "数据库未连接"
            return
        }
        var rd = {
            "role_name": name,
            "is_default": 0,
            "description": addRoleDialog.description.trim(),
            "creator": "system",
            "modifier": "system"
        }
        var id = databaseManager.createRole(rd)
        if (id > 0) {
            addRoleDialog.close()
            loadRoles()
        } else {
            addRoleDialog.errorMessage = "保存失败，角色名称可能已存在"
        }
    }

    function showEditRoleDialog() {
        if (selectedRowIndex < 0 || selectedRowIndex >= roleList.length) return
        var row = roleList[selectedRowIndex]
        editRoleDialog.roleId = row.role_id
        editRoleDialog.roleName = row.role_name || ""
        editRoleDialog.isDefaultIndex = (row.is_default === 1 || row.is_default === "1") ? 1 : 0
        editRoleDialog.description = row.description || ""
        editRoleDialog.isSystemPreset = (row.is_default === 1 || row.is_default === "1")
        editRoleDialog.open()
    }

    function saveEditRole() {
        var name = editRoleDialog.roleName.trim()
        if (!name) {
            editRoleDialog.errorMessage = "请输入角色名称"
            return
        }
        if (typeof databaseManager === "undefined" || !databaseManager) {
            editRoleDialog.errorMessage = "数据库未连接"
            return
        }
        var rd = {
            "role_name": name,
            "is_default": editRoleDialog.isDefaultIndex,
            "description": editRoleDialog.description.trim(),
            "modifier": "system"
        }
        if (databaseManager.updateRole(editRoleDialog.roleId, rd)) {
            editRoleDialog.close()
            loadRoles()
        } else {
            editRoleDialog.errorMessage = "保存失败，角色名称可能已存在"
        }
    }

    function showDeleteConfirm() {
        if (selectedRowIndex < 0 || selectedRowIndex >= roleList.length) return
        var row = roleList[selectedRowIndex]
        var isSystemPreset = (row.is_default === 1 || row.is_default === "1")
        if (isSystemPreset) {
            deleteConfirmDialog.isSystemPreset = true
            deleteConfirmDialog.roleName = row.role_name || ""
            deleteConfirmDialog.roleId = -1
            deleteConfirmDialog.open()
        } else {
            deleteConfirmDialog.isSystemPreset = false
            deleteConfirmDialog.roleName = row.role_name || ""
            deleteConfirmDialog.roleId = row.role_id
            deleteConfirmDialog.open()
        }
    }

    function doDeleteRole() {
        if (deleteConfirmDialog.roleId <= 0) return
        if (typeof databaseManager === "undefined" || !databaseManager) return
        if (databaseManager.softDeleteRole(deleteConfirmDialog.roleId)) {
            deleteConfirmDialog.close()
            selectedRowIndex = -1
            loadRoles()
        }
    }

    onSelectedRowIndexChanged: loadRoleFunctions()

    Component.onCompleted: {
        loadRoles()
        loadFunctions()
    }

    Dialog {
        id: addRoleDialog
        title: "新增角色"
        modal: true
        parent: roleManagementView
        anchors.centerIn: parent
        width: Math.min(400, roleManagementView.width - 40)
        palette: Palette {
            text: Theme.inputTextColor
            windowText: Theme.inputTextColor
            placeholderText: Theme.inputPlaceholderTextColor
            brightText: Theme.inputTextColor
        }
        property string roleName: ""
        property string description: ""
        property string errorMessage: ""

        contentItem: ColumnLayout {
            spacing: Theme.spacingM
            Text {
                Layout.fillWidth: true
                text: addRoleDialog.errorMessage
                color: Theme.errorColor
                font.pixelSize: Theme.fontSizeSmall
                visible: addRoleDialog.errorMessage !== ""
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "角色名称:"; Layout.preferredWidth: 80; font.pixelSize: Theme.fontSizeBody }
                Bench.FigmaTextField {
                    id: roleNameField
                    Layout.fillWidth: true
                    placeholderText: "请输入角色名称"
                    text: addRoleDialog.roleName
                    onTextChanged: { addRoleDialog.roleName = text; addRoleDialog.errorMessage = "" }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                Text { text: "描述:"; Layout.preferredWidth: 80; font.pixelSize: Theme.fontSizeBody }
                TextArea {
                    id: descField
                    Layout.fillWidth: true
                    Layout.preferredHeight: 80
                    placeholderText: "请输入角色描述（可选）"
                    text: addRoleDialog.description
                    onTextChanged: addRoleDialog.description = text
                }
            }
        }
        footer: RowLayout {
            Item { Layout.fillWidth: true }
            Bench.FigmaButton { text: "取消"; onClicked: addRoleDialog.close() }
            Bench.FigmaButton {
                text: "保存"
                onClicked: {
                    var name = addRoleDialog.roleName.trim()
                    if (!name) {
                        addRoleDialog.errorMessage = "请输入角色名称"
                        return
                    }
                    addRoleDialog.errorMessage = ""
                    saveNewRole()
                }
            }
        }
        onOpened: { roleNameField.forceActiveFocus(); addRoleDialog.errorMessage = "" }
    }

    Dialog {
        id: editRoleDialog
        title: "编辑角色"
        modal: true
        parent: roleManagementView
        anchors.centerIn: parent
        width: Math.min(400, roleManagementView.width - 40)
        palette: Palette {
            text: Theme.inputTextColor
            windowText: Theme.inputTextColor
            placeholderText: Theme.inputPlaceholderTextColor
            brightText: Theme.inputTextColor
        }
        property int roleId: -1
        property string roleName: ""
        property int isDefaultIndex: 0
        property string description: ""
        property bool isSystemPreset: false
        property string errorMessage: ""

        contentItem: ColumnLayout {
            spacing: Theme.spacingM
            Text {
                Layout.fillWidth: true
                text: editRoleDialog.errorMessage
                color: Theme.errorColor
                font.pixelSize: Theme.fontSizeSmall
                visible: editRoleDialog.errorMessage !== ""
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "角色名称:"; Layout.preferredWidth: 80; font.pixelSize: Theme.fontSizeBody }
                Bench.FigmaTextField {
                    id: editRoleNameField
                    Layout.fillWidth: true
                    placeholderText: "请输入角色名称"
                    text: editRoleDialog.roleName
                    readOnly: editRoleDialog.isSystemPreset
                    onTextChanged: { editRoleDialog.roleName = text; editRoleDialog.errorMessage = "" }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                Text { text: "描述:"; Layout.preferredWidth: 80; font.pixelSize: Theme.fontSizeBody }
                TextArea {
                    id: editDescField
                    Layout.fillWidth: true
                    Layout.preferredHeight: 80
                    placeholderText: "请输入角色描述（可选）"
                    text: editRoleDialog.description
                    onTextChanged: editRoleDialog.description = text
                }
            }
        }
        footer: RowLayout {
            Item { Layout.fillWidth: true }
            Bench.FigmaButton { text: "取消"; onClicked: editRoleDialog.close() }
            Bench.FigmaButton {
                text: "保存"
                onClicked: {
                    var name = editRoleDialog.roleName.trim()
                    if (!name) {
                        editRoleDialog.errorMessage = "请输入角色名称"
                        return
                    }
                    editRoleDialog.errorMessage = ""
                    saveEditRole()
                }
            }
        }
        onOpened: { editRoleNameField.forceActiveFocus(); editRoleDialog.errorMessage = "" }
    }

    Dialog {
        id: deleteConfirmDialog
        title: "删除角色"
        modal: true
        parent: roleManagementView
        anchors.centerIn: parent
        width: Math.min(360, roleManagementView.width - 40)
        property int roleId: -1
        property string roleName: ""
        property bool isSystemPreset: false

        contentItem: Text {
            text: deleteConfirmDialog.isSystemPreset
                ? "该角色「" + deleteConfirmDialog.roleName + "」为系统预定义角色，不能删除。"
                : "确定要删除角色「" + deleteConfirmDialog.roleName + "」吗？"
            font.pixelSize: Theme.fontSizeBody
            wrapMode: Text.WordWrap
        }
        footer: RowLayout {
            Item { Layout.fillWidth: true }
            Bench.FigmaButton {
                text: deleteConfirmDialog.isSystemPreset ? "确定" : "取消"
                onClicked: deleteConfirmDialog.close()
            }
            Bench.FigmaButton {
                text: "删除"
                visible: !deleteConfirmDialog.isSystemPreset
                onClicked: doDeleteRole()
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.spacingXL
        spacing: Theme.spacingM

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingS
            Bench.FigmaButton { text: "新增"; Layout.preferredWidth: 80; Layout.preferredHeight: 36; onClicked: showAddRoleDialog() }
            Bench.FigmaButton { text: "编辑"; Layout.preferredWidth: 80; Layout.preferredHeight: 36; onClicked: showEditRoleDialog() }
            Bench.FigmaButton { text: "删除"; Layout.preferredWidth: 80; Layout.preferredHeight: 36; onClicked: showDeleteConfirm() }
            Bench.FigmaButton { text: "刷新"; Layout.preferredWidth: 80; Layout.preferredHeight: 36; onClicked: { loadRoles(); loadFunctions() } }
            Bench.FigmaButton {
                text: "保存权限"
                Layout.preferredWidth: 90
                Layout.preferredHeight: 36
                enabled: selectedRowIndex >= 0 && !isAdminRole
                onClicked: saveRoleFunctions()
            }
            Item { Layout.fillWidth: true }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Theme.spacingM

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 400
                Layout.minimumWidth: 200
                color: Theme.surfaceColor
                border.color: Theme.borderColor
                border.width: 1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 1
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
                        model: roleManagementView.roleList
                        currentIndex: roleManagementView.selectedRowIndex

                        delegate: Rectangle {
                            width: roleListView.width
                            height: 44
                            color: index === roleManagementView.selectedRowIndex ? "#E3F2FD" : (index % 2 === 0 ? Theme.surfaceColor : "#FAFAFA")
                            readonly property var row: modelData || {}
                            readonly property string systemPresetText: (row.is_default === 1 || row.is_default === "1") ? "系统预设" : "自定义"

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 16
                                anchors.rightMargin: 16
                                spacing: 0
                                Text { Layout.preferredWidth: roleManagementView.colRoleId; text: String(row.role_id || ""); font.pixelSize: Theme.fontSizeSmall; color: index === roleManagementView.selectedRowIndex ? Theme.primaryColor : Theme.textPrimary }
                                Text { Layout.preferredWidth: roleManagementView.colRoleName; text: row.role_name || ""; font.pixelSize: Theme.fontSizeSmall; color: index === roleManagementView.selectedRowIndex ? Theme.primaryColor : Theme.textPrimary }
                                Text { Layout.preferredWidth: roleManagementView.colSystemPreset; text: systemPresetText; font.pixelSize: Theme.fontSizeSmall; color: index === roleManagementView.selectedRowIndex ? Theme.primaryColor : Theme.textPrimary }
                                Text { Layout.fillWidth: true; text: row.description || ""; font.pixelSize: Theme.fontSizeSmall; color: index === roleManagementView.selectedRowIndex ? Theme.primaryColor : Theme.textPrimary; elide: Text.ElideRight }
                            }
                            MouseArea { anchors.fill: parent; onClicked: roleManagementView.selectedRowIndex = index }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 200
                color: Theme.surfaceColor
                border.color: Theme.borderColor
                border.width: 1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 1
                    spacing: 0

                    Text {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 36
                        Layout.leftMargin: 12
                        verticalAlignment: Text.AlignVCenter
                        text: selectedRowIndex >= 0 ? "角色功能" + (isAdminRole ? "（管理员拥有全部权限）" : "") : "请先选择角色"
                        font.pixelSize: Theme.fontSizeBody
                        font.bold: true
                        color: Theme.textPrimary
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: Theme.borderColor
                    }

                    ScrollView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true

                        ListView {
                            id: funcTreeView
                            model: roleManagementView.treeFlattened

                            delegate: Rectangle {
                                width: funcTreeView.width
                                height: 32
                                color: index % 2 === 0 ? Theme.surfaceColor : "#FAFAFA"

                                readonly property var itemData: modelData || {}
                                readonly property var node: itemData.node || {}
                                readonly property int depth: itemData.depth || 0
                                readonly property bool hasChildren: itemData.hasChildren || false
                                readonly property bool expanded: itemData.expanded !== false
                                readonly property int funcId: node.func_id || 0
                                readonly property bool checked: roleManagementView.hasFunction(funcId)
                                readonly property bool checkDisabled: roleManagementView.isAdminRole

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8 + depth * 20
                                    anchors.rightMargin: 8
                                    spacing: 4

                                    Text {
                                        Layout.preferredWidth: 16
                                        Layout.preferredHeight: 16
                                        Layout.alignment: Qt.AlignVCenter
                                        text: hasChildren ? (expanded ? "▼" : "▶") : " "
                                        font.pixelSize: 10
                                        color: Theme.textSecondary
                                        visible: hasChildren
                                    }

                                    Bench.FigmaCheckBox {
                                        Layout.preferredWidth: 20
                                        Layout.preferredHeight: 20
                                        Layout.alignment: Qt.AlignVCenter
                                        checked: roleManagementView.hasFunction(funcId)
                                        enabled: !roleManagementView.isAdminRole
                                        onToggled: {
                                            if (!roleManagementView.isAdminRole) {
                                                roleManagementView.toggleFunction(funcId)
                                            }
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: node.func_name || ""
                                        font.pixelSize: Theme.fontSizeSmall
                                        color: Theme.textPrimary
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        if (hasChildren) {
                                            roleManagementView.toggleExpand(funcId)
                                        } else if (!checkDisabled) {
                                            roleManagementView.toggleFunction(funcId)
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
