import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import qtbase
import QmlBenchtop 1.0

/// 安全审计：数据来自 sys_audit_trail；分类与时间筛选在服务端 queryAuditTrail 中完成。
Rectangle {
    id: root
    color: Theme.backgroundColor

    readonly property int categoryUser: 0
    readonly property int categorySoftware: 1
    readonly property int categoryData: 2
    readonly property int categoryConfig: 3
    readonly property int categoryInstrument: 4

    property int currentCategory: categoryUser
    property string filterUser: ""
    property string filterOpKeyword: ""
    property string searchText: ""
    property string dateStart: ""
    property string dateEnd: ""

    property var auditRows: []

    function loadAudit() {
        if (typeof databaseManager === "undefined" || !databaseManager) {
            auditRows = []
            return
        }
        auditRows = databaseManager.queryAuditTrail(
            dateStart, dateEnd, filterUser, filterOpKeyword, searchText, currentCategory, 500, 0) || []
    }

    function opStyleForRow(opObject) {
        var t = (opObject || "").toString()
        if (t.indexOf("删除") >= 0)
            return { bg: "#FDEDEC", fg: "#E74C3C", lab: "删除" }
        if (t.indexOf("创建") >= 0)
            return { bg: "#E3F2FD", fg: "#1976D2", lab: "创建" }
        if (t.indexOf("更新") >= 0 || t.indexOf("修改") >= 0)
            return { bg: "#FEF5E7", fg: "#F39C12", lab: "修改" }
        return { bg: "#F0F0F0", fg: Theme.textSecondary, lab: "操作" }
    }

    FileDialog {
        id: exportAuditDialog
        title: "导出审计记录"
        fileMode: FileDialog.SaveFile
        defaultSuffix: "tsv"
        nameFilters: [ "Tab 文本 (*.tsv)", "所有文件 (*)" ]
        onAccepted: {
            var path = exportAuditDialog.selectedFile.toString()
            if (path.indexOf("file:///") === 0) {
                path = path.replace(/^(file:\/\/\/)/, "")
                if (Qt.platform.os === "windows" && path.length > 0 && path.charAt(0) === "/")
                    path = path.substring(1)
            }
            if (typeof databaseManager !== "undefined" && databaseManager)
                databaseManager.exportAuditTrailToFile(path, root.dateStart, root.dateEnd, root.filterUser,
                                                       root.filterOpKeyword, root.searchText, root.currentCategory, 8000)
        }
    }

    Component.onCompleted: {
        var d0 = new Date()
        d0.setDate(d0.getDate() - 30)
        dateStart = Qt.formatDate(d0, "yyyy-MM-dd")
        dateEnd = Qt.formatDate(new Date(), "yyyy-MM-dd")
        loadAudit()
    }

    onCurrentCategoryChanged: Qt.callLater(loadAudit)
    onDateStartChanged: Qt.callLater(loadAudit)
    onDateEndChanged: Qt.callLater(loadAudit)
    onFilterUserChanged: Qt.callLater(loadAudit)
    onFilterOpKeywordChanged: Qt.callLater(loadAudit)

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.spacingXL
        spacing: Theme.spacingM

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingL

            ColumnLayout {
                spacing: 4
                Layout.fillWidth: true

                Text {
                    text: "安全策略与审计"
                    font.pixelSize: Theme.fontSizeH2
                    font.bold: true
                    color: Theme.textPrimary
                }
                Text {
                    text: "审计日志服务：基于 sys_audit_trail 记录用户/角色/权限变更、身份验证及仪器调谐关键动作（op_type 含「仪器」的可归入「仪器」类），可按分类与时间筛选"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textSecondary
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }

            RowLayout {
                spacing: Theme.spacingS
                FigmaButton {
                    text: "刷新"
                    flat: true
                    onClicked: loadAudit()
                }
                FigmaButton {
                    text: "导出"
                    flat: true
                    enabled: typeof databaseManager !== "undefined" && databaseManager
                    onClicked: exportAuditDialog.open()
                }
            }
        }

        TabBar {
            id: catBar
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            currentIndex: root.currentCategory
            onCurrentIndexChanged: root.currentCategory = currentIndex

            background: Rectangle {
                anchors.fill: parent
                color: Theme.backgroundColor
            }

            Repeater {
                model: ["用户权限", "软件操作", "数据生命周期", "系统配置", "仪器与异常"]
                TabButton {
                    required property string modelData
                    text: modelData
                    font.pixelSize: Theme.fontSizeSmall
                    leftPadding: Theme.spacingM
                    rightPadding: Theme.spacingM
                    background: Rectangle {
                        anchors.fill: parent
                        color: parent.checked ? Theme.primaryColor : Theme.surfaceColor
                        border.width: 1
                        border.color: parent.checked ? Theme.primaryColor : Theme.borderColor
                        radius: Theme.radiusSmall
                    }
                    contentItem: Text {
                        text: parent.text
                        font.pixelSize: Theme.fontSizeSmall
                        color: parent.checked ? "#FFFFFF" : Theme.textPrimary
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingS

            Label {
                text: "时间范围"
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.textSecondary
            }
            FigmaTextField {
                id: startField
                implicitWidth: 120
                text: root.dateStart
                placeholderText: "YYYY-MM-DD"
                font.pixelSize: Theme.fontSizeSmall
                onEditingFinished: {
                    if (text.trim().length)
                        root.dateStart = text.trim()
                }
            }
            Label {
                text: "—"
                color: Theme.textSecondary
            }
            FigmaTextField {
                id: endField
                implicitWidth: 120
                text: root.dateEnd
                placeholderText: "YYYY-MM-DD"
                font.pixelSize: Theme.fontSizeSmall
                onEditingFinished: {
                    if (text.trim().length)
                        root.dateEnd = text.trim()
                }
            }

            Label {
                text: "用户"
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.textSecondary
            }
            FigmaComboBox {
                id: userCombo
                implicitWidth: 160
                font.pixelSize: Theme.fontSizeSmall
                model: {
                    var m = ["全部用户"]
                    if (typeof databaseManager !== "undefined" && databaseManager) {
                        var s = databaseManager.getAuditTrailUsernames()
                        if (s && s.length) {
                            var parts = s.split(",")
                            for (var i = 0; i < parts.length; i++) {
                                if (parts[i].length)
                                    m.push(parts[i])
                            }
                        }
                    }
                    return m
                }
                onActivated: function (index) {
                    root.filterUser = index <= 0 ? "" : model[index]
                }
                Component.onCompleted: currentIndex = 0
            }

            Label {
                text: "操作"
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.textSecondary
            }
            FigmaTextField {
                id: opKeywordField
                implicitWidth: 120
                placeholderText: "类型/对象"
                font.pixelSize: Theme.fontSizeSmall
                onEditingFinished: root.filterOpKeyword = text.trim()
            }

            FigmaTextField {
                id: searchField
                Layout.fillWidth: true
                implicitHeight: 32
                placeholderText: "搜索类型、对象或详情…"
                font.pixelSize: Theme.fontSizeSmall
                selectByMouse: true
            }
            FigmaButton {
                text: "搜索"
                flat: true
                onClicked: {
                    root.searchText = searchField.text
                    loadAudit()
                }
            }
        }

        Text {
            Layout.fillWidth: true
            font.pixelSize: Theme.fontSizeCaption
            color: Theme.textSecondary
            wrapMode: Text.WordWrap
            text: "共 " + auditRows.length + " 条 · 时间 " + dateStart + " — " + dateEnd
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Theme.radiusMedium
            color: Theme.surfaceColor
            border.width: 1
            border.color: Theme.borderColor

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 1
                spacing: 0

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    color: Theme.logStatInfoBg

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacingM
                        anchors.rightMargin: Theme.spacingM
                        spacing: 6

                        Label {
                            Layout.preferredWidth: 150
                            text: "操作时间"
                            font.bold: true
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.textPrimary
                        }
                        Label {
                            Layout.preferredWidth: 120
                            text: "用户"
                            font.bold: true
                            font.pixelSize: Theme.fontSizeSmall
                        }
                        Label {
                            Layout.preferredWidth: 120
                            text: "操作分类"
                            font.bold: true
                            font.pixelSize: Theme.fontSizeSmall
                        }
                        Label {
                            Layout.preferredWidth: 120
                            text: "操作对象"
                            font.bold: true
                            font.pixelSize: Theme.fontSizeSmall
                        }
                        Label {
                            Layout.preferredWidth: 72
                            text: "标记"
                            font.bold: true
                            font.pixelSize: Theme.fontSizeSmall
                        }
                        Label {
                            Layout.fillWidth: true
                            text: "详情 / 结果"
                            font.bold: true
                            font.pixelSize: Theme.fontSizeSmall
                        }
                        Label {
                            Layout.preferredWidth: 80
                            text: "终端"
                            font.bold: true
                            font.pixelSize: Theme.fontSizeSmall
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
                        id: tableList
                        width: parent.width
                        implicitHeight: contentHeight
                        model: auditRows
                        spacing: 0

                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            width: tableList.width
                            height: rowLay.implicitHeight + Theme.spacingM
                            color: index % 2 === 0 ? Theme.surfaceColor : Theme.backgroundColor

                            RowLayout {
                                id: rowLay
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.margins: Theme.spacingS
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 6

                                Label {
                                    Layout.preferredWidth: 150
                                    text: modelData.op_timestamp || ""
                                    font.pixelSize: Theme.fontSizeSmall
                                    color: Theme.textPrimary
                                    elide: Text.ElideRight
                                }
                                Label {
                                    Layout.preferredWidth: 120
                                    text: modelData.user_info || ""
                                    font.pixelSize: Theme.fontSizeSmall
                                    elide: Text.ElideRight
                                }
                                Label {
                                    Layout.preferredWidth: 120
                                    text: modelData.op_type || ""
                                    font.pixelSize: Theme.fontSizeSmall
                                    elide: Text.ElideRight
                                }
                                Label {
                                    Layout.preferredWidth: 120
                                    text: modelData.op_object || ""
                                    font.pixelSize: Theme.fontSizeSmall
                                    elide: Text.ElideRight
                                }

                                Rectangle {
                                    Layout.preferredWidth: 72
                                    Layout.preferredHeight: 22
                                    radius: 4
                                    color: {
                                        var st = root.opStyleForRow(modelData.op_object)
                                        return st.bg
                                    }

                                    Label {
                                        anchors.centerIn: parent
                                        text: root.opStyleForRow(modelData.op_object).lab
                                        font.pixelSize: Theme.fontSizeCaption
                                        color: root.opStyleForRow(modelData.op_object).fg
                                    }
                                }

                                Label {
                                    Layout.fillWidth: true
                                    text: {
                                        var nv = modelData.new_value ? String(modelData.new_value) : ""
                                        var r = modelData.op_result ? String(modelData.op_result) : ""
                                        var line = nv
                                        if (r.length && nv.length)
                                            line += " · "
                                        line += r
                                        return line
                                    }
                                    font.pixelSize: Theme.fontSizeSmall
                                    color: Theme.textSecondary
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 4
                                }

                                Label {
                                    Layout.preferredWidth: 80
                                    text: modelData.terminal_info || "—"
                                    font.pixelSize: Theme.fontSizeCaption
                                    color: Theme.textSecondary
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
