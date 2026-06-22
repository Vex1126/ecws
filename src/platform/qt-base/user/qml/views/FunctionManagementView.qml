import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0 as Bench

Rectangle {
    id: functionManagementView
    color: Theme.surfaceColor

    property int selectedTreeNodeId: -1
    property int selectedRowIndex: -1

    readonly property int colFuncId: 80
    readonly property int colFuncName: 150
    readonly property int colFuncKey: 180
    readonly property int colModuleName: 120
    readonly property int colParentId: 80
    readonly property int colRemark: 200

    property var functionList: []
    property var treeFlattened: []
    property var expandedIds: ({})
    property var tableData: []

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
            var id = item.func_id
            byId[id] = { data: item, children: [] }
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

    function getTableData() {
        var parentId = selectedTreeNodeId
        var result = []
        for (var i = 0; i < functionList.length; i++) {
            var item = functionList[i]
            var pid = item.parent_id || 0
            if (parentId < 0 && pid === 0) {
                result.push(item)
            } else if (parentId >= 0 && pid === parentId) {
                result.push(item)
            }
        }
        return result
    }

    function refreshTableData() {
        tableData = getTableData()
    }

    function buildParentOptions() {
        var opts = [{ id: 0, name: "根" }]
        for (var i = 0; i < treeFlattened.length; i++) {
            var n = treeFlattened[i].node
            var d = treeFlattened[i].depth || 0
            var prefix = ""
            for (var j = 0; j < d; j++) prefix += " "
            opts.push({ id: n.func_id, name: prefix + (n.func_name || "") })
        }
        return opts
    }

    function showAddFunctionDialog() {
        addFunctionDialog.funcName = ""
        addFunctionDialog.funcKey = ""
        addFunctionDialog.parentId = selectedTreeNodeId >= 0 ? selectedTreeNodeId : 0
        var parentName = ""
        if (addFunctionDialog.parentId > 0) {
            var p = getNodeById(addFunctionDialog.parentId)
            if (p) parentName = p.func_name || ""
        }
        addFunctionDialog.moduleName = parentName
        addFunctionDialog.remark = ""
        addFunctionDialog.parentOptions = buildParentOptions()
        addFunctionDialog.open()
    }

    function saveNewFunction() {
        var name = addFunctionDialog.funcName.trim()
        var key = addFunctionDialog.funcKey.trim()
        if (!name || !key) return
        if (typeof databaseManager === "undefined" || !databaseManager) {
            addFunctionDialog.errorMessage = "数据库未连接"
            return
        }
        var funcData = {
            "func_name": name,
            "func_key": key,
            "module_name": addFunctionDialog.moduleName.trim(),
            "parent_id": addFunctionDialog.parentId,
            "remark": addFunctionDialog.remark.trim(),
            "creator": "system",
            "modifier": "system"
        }
        var id = databaseManager.createFunction(funcData)
        if (id > 0) {
            addFunctionDialog.close()
            loadFunctions()
        } else {
            addFunctionDialog.errorMessage = "保存失败，功能标识可能已存在"
        }
    }

    function getNodeById(funcId) {
        for (var i = 0; i < functionList.length; i++) {
            if (functionList[i].func_id === funcId) return functionList[i]
        }
        return null
    }

    function showEditFunctionDialog() {
        var row = null
        var tableData = getTableData()
        if (selectedRowIndex >= 0 && selectedRowIndex < tableData.length) {
            row = tableData[selectedRowIndex]
        } else if (selectedTreeNodeId >= 0 && !hasChildren(selectedTreeNodeId)) {
            row = getNodeById(selectedTreeNodeId)
        }
        if (!row) return
        editFunctionDialog.funcId = row.func_id
        editFunctionDialog.funcName = row.func_name || ""
        editFunctionDialog.funcKey = row.func_key || ""
        editFunctionDialog.moduleName = row.module_name || ""
        editFunctionDialog.parentId = row.parent_id || 0
        editFunctionDialog.remark = row.remark || ""
        editFunctionDialog.parentOptions = buildParentOptions()
        editFunctionDialog.open()
    }

    function saveEditFunction() {
        var name = editFunctionDialog.funcName.trim()
        var key = editFunctionDialog.funcKey.trim()
        if (!name || !key) {
            editFunctionDialog.errorMessage = "请输入功能名称和功能标识"
            return
        }
        if (typeof databaseManager === "undefined" || !databaseManager) {
            editFunctionDialog.errorMessage = "数据库未连接"
            return
        }
        var funcData = {
            "func_name": name,
            "func_key": key,
            "module_name": editFunctionDialog.moduleName.trim(),
            "parent_id": editFunctionDialog.parentId,
            "remark": editFunctionDialog.remark.trim(),
            "modifier": "system"
        }
        if (databaseManager.updateFunction(editFunctionDialog.funcId, funcData)) {
            editFunctionDialog.close()
            loadFunctions()
        } else {
            editFunctionDialog.errorMessage = "保存失败，功能标识可能已存在"
        }
    }

    function hasChildren(funcId) {
        for (var i = 0; i < functionList.length; i++) {
            var pid = functionList[i].parent_id || 0
            if (pid === funcId) return true
        }
        return false
    }

    function showDeleteConfirm() {
        var row = null
        var tableData = getTableData()
        if (selectedRowIndex >= 0 && selectedRowIndex < tableData.length) {
            row = tableData[selectedRowIndex]
        } else if (selectedTreeNodeId >= 0 && !hasChildren(selectedTreeNodeId)) {
            row = getNodeById(selectedTreeNodeId)
        }
        if (!row) return
        if (hasChildren(row.func_id)) {
            hasChildrenWarningDialog.funcName = row.func_name || ""
            hasChildrenWarningDialog.open()
            return
        }
        deleteConfirmDialog.funcId = row.func_id
        deleteConfirmDialog.funcName = row.func_name || ""
        deleteConfirmDialog.open()
    }

    function doDeleteFunction() {
        if (deleteConfirmDialog.funcId <= 0) return
        if (typeof databaseManager === "undefined" || !databaseManager) return
        if (databaseManager.softDeleteFunction(deleteConfirmDialog.funcId)) {
            deleteConfirmDialog.close()
            selectedRowIndex = -1
            loadFunctions()
        }
    }

    onSelectedTreeNodeIdChanged: refreshTableData()
    onFunctionListChanged: {
        buildTree()
        refreshTableData()
    }

    Component.onCompleted: loadFunctions()

    Dialog {
        id: addFunctionDialog
        title: "新增功能"
        modal: true
        parent: functionManagementView
        anchors.centerIn: parent
        width: Math.min(450, functionManagementView.width - 40)
        palette: Palette {
            text: Theme.inputTextColor
            windowText: Theme.inputTextColor
            placeholderText: Theme.inputPlaceholderTextColor
            brightText: Theme.inputTextColor
        }
        property string funcName: ""
        property string funcKey: ""
        property string moduleName: ""
        property int parentId: 0
        property var parentOptions: []
        property string remark: ""
        property string errorMessage: ""

        contentItem: ColumnLayout {
            spacing: Theme.spacingM
            Text {
                Layout.fillWidth: true
                text: addFunctionDialog.errorMessage
                color: Theme.errorColor
                font.pixelSize: Theme.fontSizeSmall
                visible: addFunctionDialog.errorMessage !== ""
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "功能名称:"; Layout.preferredWidth: 80; font.pixelSize: Theme.fontSizeBody }
                Bench.FigmaTextField {
                    id: addFuncNameField
                    Layout.fillWidth: true
                    placeholderText: "如：启动数据采集"
                    text: addFunctionDialog.funcName
                    onTextChanged: { addFunctionDialog.funcName = text; addFunctionDialog.errorMessage = "" }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "功能标识:"; Layout.preferredWidth: 80; font.pixelSize: Theme.fontSizeBody }
                Bench.FigmaTextField {
                    id: addFuncKeyField
                    Layout.fillWidth: true
                    placeholderText: "如：acquire.start"
                    text: addFunctionDialog.funcKey
                    onTextChanged: { addFunctionDialog.funcKey = text; addFunctionDialog.errorMessage = "" }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "父节点:"; Layout.preferredWidth: 80; font.pixelSize: Theme.fontSizeBody }
                Bench.FigmaComboBox {
                    id: addParentCombo
                    Layout.fillWidth: true
                    model: addFunctionDialog.parentOptions || []
                    textRole: "name"
                    valueRole: "id"
                    onActivated: function(index) {
                        var opts = addFunctionDialog.parentOptions || []
                        if (index >= 0 && index < opts.length) {
                            addFunctionDialog.parentId = opts[index].id
                            var p = opts[index].id > 0 ? getNodeById(opts[index].id) : null
                            addFunctionDialog.moduleName = p ? (p.func_name || "") : ""
                        }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "所属模块:"; Layout.preferredWidth: 80; font.pixelSize: Theme.fontSizeBody }
                Bench.FigmaTextField {
                    id: addModuleField
                    Layout.fillWidth: true
                    placeholderText: "如：采集管理（可选）"
                    text: addFunctionDialog.moduleName
                    onTextChanged: addFunctionDialog.moduleName = text
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                Text { text: "描述:"; Layout.preferredWidth: 80; font.pixelSize: Theme.fontSizeBody }
                TextArea {
                    id: addRemarkField
                    Layout.fillWidth: true
                    Layout.preferredHeight: 60
                    placeholderText: "请输入描述（可选）"
                    text: addFunctionDialog.remark
                    onTextChanged: addFunctionDialog.remark = text
                }
            }
        }
        footer: RowLayout {
            Item { Layout.fillWidth: true }
            Bench.FigmaButton { text: "取消"; onClicked: addFunctionDialog.close() }
            Bench.FigmaButton {
                text: "保存"
                onClicked: {
                    var name = addFunctionDialog.funcName.trim()
                    var key = addFunctionDialog.funcKey.trim()
                    if (!name || !key) {
                        addFunctionDialog.errorMessage = "请输入功能名称和功能标识"
                        return
                    }
                    addFunctionDialog.errorMessage = ""
                    saveNewFunction()
                }
            }
        }
        onOpened: {
            addFuncNameField.forceActiveFocus()
            errorMessage = ""
            var opts = addFunctionDialog.parentOptions || []
            var idx = 0
            for (var i = 0; i < opts.length; i++) {
                if (opts[i].id === addFunctionDialog.parentId) {
                    idx = i
                    break
                }
            }
            addParentCombo.currentIndex = idx
        }
    }

    Dialog {
        id: editFunctionDialog
        title: "编辑功能"
        modal: true
        parent: functionManagementView
        anchors.centerIn: parent
        width: Math.min(450, functionManagementView.width - 40)
        palette: Palette {
            text: Theme.inputTextColor
            windowText: Theme.inputTextColor
            placeholderText: Theme.inputPlaceholderTextColor
            brightText: Theme.inputTextColor
        }
        property int funcId: -1
        property string funcName: ""
        property string funcKey: ""
        property string moduleName: ""
        property int parentId: 0
        property var parentOptions: []
        property string remark: ""
        property string errorMessage: ""

        contentItem: ColumnLayout {
            spacing: Theme.spacingM
            Text {
                Layout.fillWidth: true
                text: editFunctionDialog.errorMessage
                color: Theme.errorColor
                font.pixelSize: Theme.fontSizeSmall
                visible: editFunctionDialog.errorMessage !== ""
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "功能名称:"; Layout.preferredWidth: 80; font.pixelSize: Theme.fontSizeBody }
                Bench.FigmaTextField {
                    id: editFuncNameField
                    Layout.fillWidth: true
                    placeholderText: "如：启动数据采集"
                    text: editFunctionDialog.funcName
                    onTextChanged: { editFunctionDialog.funcName = text; editFunctionDialog.errorMessage = "" }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "功能标识:"; Layout.preferredWidth: 80; font.pixelSize: Theme.fontSizeBody }
                Bench.FigmaTextField {
                    id: editFuncKeyField
                    Layout.fillWidth: true
                    placeholderText: "如：acquire.start"
                    text: editFunctionDialog.funcKey
                    onTextChanged: { editFunctionDialog.funcKey = text; editFunctionDialog.errorMessage = "" }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "父节点:"; Layout.preferredWidth: 80; font.pixelSize: Theme.fontSizeBody }
                Bench.FigmaComboBox {
                    id: editParentCombo
                    Layout.fillWidth: true
                    model: editFunctionDialog.parentOptions || []
                    textRole: "name"
                    valueRole: "id"
                    onActivated: function(index) {
                        var opts = editFunctionDialog.parentOptions || []
                        if (index >= 0 && index < opts.length) {
                            editFunctionDialog.parentId = opts[index].id
                            var p = opts[index].id > 0 ? getNodeById(opts[index].id) : null
                            editFunctionDialog.moduleName = p ? (p.func_name || "") : ""
                        }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "所属模块:"; Layout.preferredWidth: 80; font.pixelSize: Theme.fontSizeBody }
                Bench.FigmaTextField {
                    id: editModuleField
                    Layout.fillWidth: true
                    placeholderText: "如：采集管理（可选）"
                    text: editFunctionDialog.moduleName
                    onTextChanged: editFunctionDialog.moduleName = text
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                Text { text: "描述:"; Layout.preferredWidth: 80; font.pixelSize: Theme.fontSizeBody }
                TextArea {
                    id: editRemarkField
                    Layout.fillWidth: true
                    Layout.preferredHeight: 60
                    placeholderText: "请输入描述（可选）"
                    text: editFunctionDialog.remark
                    onTextChanged: editFunctionDialog.remark = text
                }
            }
        }
        footer: RowLayout {
            Item { Layout.fillWidth: true }
            Bench.FigmaButton { text: "取消"; onClicked: editFunctionDialog.close() }
            Bench.FigmaButton {
                text: "保存"
                onClicked: {
                    var name = editFunctionDialog.funcName.trim()
                    var key = editFunctionDialog.funcKey.trim()
                    if (!name || !key) {
                        editFunctionDialog.errorMessage = "请输入功能名称和功能标识"
                        return
                    }
                    editFunctionDialog.errorMessage = ""
                    saveEditFunction()
                }
            }
        }
        onOpened: {
            editFuncNameField.forceActiveFocus()
            errorMessage = ""
            var opts = editFunctionDialog.parentOptions || []
            var idx = 0
            for (var i = 0; i < opts.length; i++) {
                if (opts[i].id === editFunctionDialog.parentId) {
                    idx = i
                    break
                }
            }
            editParentCombo.currentIndex = idx
        }
    }

    Dialog {
        id: hasChildrenWarningDialog
        title: "无法删除"
        modal: true
        parent: functionManagementView
        anchors.centerIn: parent
        width: Math.min(360, functionManagementView.width - 40)
        property string funcName: ""

        contentItem: Text {
            text: "功能「" + hasChildrenWarningDialog.funcName + "」存在子节点，请先删除子节点再操作。"
            font.pixelSize: Theme.fontSizeBody
            wrapMode: Text.WordWrap
        }
        footer: RowLayout {
            Item { Layout.fillWidth: true }
            Bench.FigmaButton { text: "确定"; onClicked: hasChildrenWarningDialog.close() }
        }
    }

    Dialog {
        id: deleteConfirmDialog
        title: "删除功能"
        modal: true
        parent: functionManagementView
        anchors.centerIn: parent
        width: Math.min(360, functionManagementView.width - 40)
        property int funcId: -1
        property string funcName: ""

        contentItem: Text {
            text: "确定要删除功能「" + deleteConfirmDialog.funcName + "」吗？"
            font.pixelSize: Theme.fontSizeBody
            wrapMode: Text.WordWrap
        }
        footer: RowLayout {
            Item { Layout.fillWidth: true }
            Bench.FigmaButton { text: "取消"; onClicked: deleteConfirmDialog.close() }
            Bench.FigmaButton { text: "删除"; onClicked: doDeleteFunction() }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.spacingXL
        spacing: Theme.spacingM

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingS
            Bench.FigmaButton { text: "新增"; Layout.preferredWidth: 80; Layout.preferredHeight: 36; onClicked: showAddFunctionDialog() }
            Bench.FigmaButton { text: "编辑"; Layout.preferredWidth: 80; Layout.preferredHeight: 36; onClicked: showEditFunctionDialog() }
            Bench.FigmaButton { text: "删除"; Layout.preferredWidth: 80; Layout.preferredHeight: 36; onClicked: showDeleteConfirm() }
            Bench.FigmaButton { text: "刷新"; Layout.preferredWidth: 80; Layout.preferredHeight: 36; onClicked: loadFunctions() }
            Item { Layout.fillWidth: true }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Theme.spacingM

            Rectangle {
                Layout.preferredWidth: 260
                Layout.fillHeight: true
                color: Theme.surfaceColor
                border.color: Theme.borderColor
                border.width: 1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 1
                    spacing: 0

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32
                        color: functionManagementView.selectedTreeNodeId === -1 ? "#E3F2FD" : Theme.surfaceColor

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 8
                            spacing: 4

                            Text { Layout.preferredWidth: 16; text: " "; font.pixelSize: 10 }
                            Text {
                                Layout.fillWidth: true
                                text: "全部"
                                font.pixelSize: Theme.fontSizeSmall
                                color: functionManagementView.selectedTreeNodeId === -1 ? Theme.primaryColor : Theme.textPrimary
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                functionManagementView.selectedTreeNodeId = -1
                                functionManagementView.selectedRowIndex = -1
                                functionManagementView.refreshTableData()
                            }
                        }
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
                            id: treeListView
                            model: functionManagementView.treeFlattened
                            currentIndex: -1

                            delegate: Rectangle {
                                width: treeListView.width
                                height: 32
                                color: {
                                    var nodeId = modelData.node ? modelData.node.func_id : -1
                                    if (nodeId === functionManagementView.selectedTreeNodeId) return "#E3F2FD"
                                    return index % 2 === 0 ? Theme.surfaceColor : "#FAFAFA"
                                }

                                readonly property var itemData: modelData || {}
                                readonly property var node: itemData.node || {}
                                readonly property int depth: itemData.depth || 0
                                readonly property bool hasChildren: itemData.hasChildren || false
                                readonly property bool expanded: itemData.expanded !== false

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

                                    Text {
                                        Layout.fillWidth: true
                                        text: node.func_name || ""
                                        font.pixelSize: Theme.fontSizeSmall
                                        color: node.func_id === functionManagementView.selectedTreeNodeId ? Theme.primaryColor : Theme.textPrimary
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        if (hasChildren) {
                                            functionManagementView.toggleExpand(node.func_id)
                                        }
                                        functionManagementView.selectedTreeNodeId = node.func_id
                                        functionManagementView.selectedRowIndex = -1
                                        functionManagementView.refreshTableData()
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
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

                            Text { Layout.preferredWidth: functionManagementView.colFuncId; text: "功能ID"; font.pixelSize: Theme.fontSizeSmall; font.bold: true; color: Theme.textPrimary }
                            Text { Layout.preferredWidth: functionManagementView.colFuncName; text: "功能名称"; font.pixelSize: Theme.fontSizeSmall; font.bold: true; color: Theme.textPrimary }
                            Text { Layout.preferredWidth: functionManagementView.colFuncKey; text: "功能标识"; font.pixelSize: Theme.fontSizeSmall; font.bold: true; color: Theme.textPrimary }
                            Text { Layout.preferredWidth: functionManagementView.colModuleName; text: "所属模块"; font.pixelSize: Theme.fontSizeSmall; font.bold: true; color: Theme.textPrimary }
                            Text { Layout.preferredWidth: functionManagementView.colParentId; text: "父级ID"; font.pixelSize: Theme.fontSizeSmall; font.bold: true; color: Theme.textPrimary }
                            Text { Layout.fillWidth: true; text: "描述"; font.pixelSize: Theme.fontSizeSmall; font.bold: true; color: Theme.textPrimary }
                        }
                    }

                    ListView {
                        id: tableListView
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        model: functionManagementView.tableData
                        currentIndex: functionManagementView.selectedRowIndex

                        delegate: Rectangle {
                            width: tableListView.width
                            height: 44
                            color: index === functionManagementView.selectedRowIndex ? "#E3F2FD" : (index % 2 === 0 ? Theme.surfaceColor : "#FAFAFA")

                            readonly property var row: modelData || {}

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 16
                                anchors.rightMargin: 16
                                spacing: 0

                                Text { Layout.preferredWidth: functionManagementView.colFuncId; text: String(row.func_id || ""); font.pixelSize: Theme.fontSizeSmall; color: index === functionManagementView.selectedRowIndex ? Theme.primaryColor : Theme.textPrimary }
                                Text { Layout.preferredWidth: functionManagementView.colFuncName; text: row.func_name || ""; font.pixelSize: Theme.fontSizeSmall; color: index === functionManagementView.selectedRowIndex ? Theme.primaryColor : Theme.textPrimary }
                                Text { Layout.preferredWidth: functionManagementView.colFuncKey; text: row.func_key || ""; font.pixelSize: Theme.fontSizeSmall; color: index === functionManagementView.selectedRowIndex ? Theme.primaryColor : Theme.textPrimary }
                                Text { Layout.preferredWidth: functionManagementView.colModuleName; text: row.module_name || ""; font.pixelSize: Theme.fontSizeSmall; color: index === functionManagementView.selectedRowIndex ? Theme.primaryColor : Theme.textPrimary }
                                Text { Layout.preferredWidth: functionManagementView.colParentId; text: String(row.parent_id || 0); font.pixelSize: Theme.fontSizeSmall; color: index === functionManagementView.selectedRowIndex ? Theme.primaryColor : Theme.textPrimary }
                                Text { Layout.fillWidth: true; text: row.remark || ""; font.pixelSize: Theme.fontSizeSmall; color: index === functionManagementView.selectedRowIndex ? Theme.primaryColor : Theme.textPrimary; elide: Text.ElideRight }
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: functionManagementView.selectedRowIndex = index
                            }
                        }
                    }
                }
            }
        }
    }
}
