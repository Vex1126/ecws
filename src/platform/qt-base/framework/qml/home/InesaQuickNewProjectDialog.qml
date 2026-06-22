import QtQuick
import QtQuick.Controls
import QtQuick.Controls as Qqc
import QtQuick.Layouts
import QtQuick.Dialogs
import qtbase
import QmlBenchtop 1.0
import "../shared/HomeSharedState.js" as HomeSharedState

/**
 * 首页「+」仅弹出「新建项目」：不打开项目管理全页。逻辑与 projects/qml/MainView 内 newProjectDialog 一致。
 */
Item {
    id: root

    function localFile(u) {
        if (!u)
            return ""
        const s = u.toString()
        if (s.startsWith("file:///"))
            return s.substring(8)
        if (s.startsWith("file://"))
            return s.substring(7)
        return s
    }

    function syncProjectsRootFromHostSession() {
        if (typeof hostSession === "undefined" || !hostSession)
            return
        var hr = hostSession.projectsRoot
        if (hr && String(hr).length > 0) {
            rootField.text = hr
            pm.projectsRoot = hr
        }
    }

    function applySavedDefaults() {
        var d = pm.loadUiDefaults()
        if (!d)
            return
        if (d.projectsRoot !== undefined && (d.projectsRoot || "").toString().length > 0) {
            rootField.text = d.projectsRoot
            pm.projectsRoot = d.projectsRoot
        }
        if (d.detectionType !== undefined)
            fDet.text = d.detectionType
        if (d.creator !== undefined)
            fCreator.text = d.creator
        if (d.methodId !== undefined)
            fMid.text = d.methodId
        if (d.methodName !== undefined)
            fMname.text = d.methodName
        if (d.methodVersion !== undefined)
            fMver.text = d.methodVersion
        if (d.methodFilePath !== undefined)
            fMpath.text = d.methodFilePath
    }

    function finishAfterCreate(batchNo) {
        pm.refresh()
        var pid = ""
        var pname = ""
        for (var i = 0; i < pm.projectCount; ++i) {
            var row = pm.projectAt(i)
            if (!row)
                continue
            if (String(row.batchNo) === String(batchNo)) {
                pid = String(row.id)
                pname = row.name !== undefined ? String(row.name) : pid
                break
            }
        }
        if (!pid.length)
            return
        var opened = pm.openProject(pid)
        var displayName = pname
        if (opened && opened.name !== undefined && String(opened.name).length > 0)
            displayName = String(opened.name)
        else if (!displayName || displayName.length === 0)
            displayName = pid
        HomeSharedState.setCurrentProject(pid, displayName)
        if (opened) {
            HomeSharedState.setCurrentMethod(
                        opened.methodId !== undefined ? opened.methodId : "",
                        opened.methodName !== undefined ? opened.methodName : "",
                        "")
        }
        var defs = pm.loadUiDefaults()
        if (!defs)
            defs = {}
        defs.lastActiveProjectId = pid
        defs.lastActiveProjectName = displayName
        var u = pm.currentUser !== undefined ? String(pm.currentUser) : ""
        defs.lastActiveUserId = u
        if (!defs.lastActiveByUser || typeof defs.lastActiveByUser !== "object")
            defs.lastActiveByUser = {}
        defs.lastActiveByUser[u] = {
            projectId: pid,
            projectName: displayName
        }
        pm.saveUiDefaults(defs)
        var absForHost = pm.projectRootAbsolutePath(pid)
        if (typeof hostSession !== "undefined" && hostSession)
            hostSession.setCurrentProject(pid, absForHost, displayName)
    }

    function open() {
        syncProjectsRootFromHostSession()
        applySavedDefaults()
        pm.refresh()
        newProjectDialog.open()
    }

    // Fallback implementation: keep home page usable even when Ms.ProjectManagement
    // module is not provided in current workspace/build.
    QtObject {
        id: pm

        property string currentUser: ((typeof databaseManager !== "undefined" && databaseManager
                                       && databaseManager.sessionUsername && String(databaseManager.sessionUsername).length > 0)
                                      ? String(databaseManager.sessionUsername)
                                      : "operator")
        property string projectsRoot: "D:/Data/INESAData"
        property string lastError: ""
        readonly property int projectCount: _projects.length

        property var _defaults: ({})
        property var _projects: []
        property int _projectSeq: 1
        property int _batchSeq: 1

        function refresh() {
            if (_projects.length > 0)
                return

            _projects = [{
                id: "P0001",
                name: "Default",
                batchNo: "B000001",
                detectionType: "",
                creator: currentUser,
                methodId: "",
                methodName: "",
                methodVersion: "",
                methodFilePath: ""
            }]
            _projectSeq = 2
            _batchSeq = 2
        }

        function loadUiDefaults() {
            return _defaults
        }

        function saveUiDefaults(defaults) {
            if (!defaults)
                return

            _defaults = Object.assign({}, _defaults, defaults)
            if (_defaults.projectsRoot !== undefined
                    && String(_defaults.projectsRoot).length > 0) {
                projectsRoot = String(_defaults.projectsRoot)
            }
        }

        function projectAt(index) {
            if (index < 0 || index >= _projects.length)
                return null
            return _projects[index]
        }

        function _pad(value, width) {
            var s = String(value)
            while (s.length < width)
                s = "0" + s
            return s
        }

        function _nextProjectId() {
            var id = "P" + _pad(_projectSeq, 4)
            _projectSeq += 1
            return id
        }

        function generateBatchNumber() {
            var now = new Date()
            var stamp = String(now.getFullYear())
                    + _pad(now.getMonth() + 1, 2)
                    + _pad(now.getDate(), 2)
                    + _pad(now.getHours(), 2)
                    + _pad(now.getMinutes(), 2)
                    + _pad(now.getSeconds(), 2)
            var batch = "B" + stamp + _pad(_batchSeq, 3)
            _batchSeq += 1
            return batch
        }

        function createProject(name, detectionType, creator, methodId, methodName, methodVersion, methodFilePath) {
            var projectName = name ? String(name).trim() : ""
            if (projectName.length === 0) {
                lastError = "Project name is required."
                return ""
            }

            if (!projectsRoot || String(projectsRoot).trim().length === 0) {
                lastError = "Projects root is empty."
                return ""
            }

            var batchNo = generateBatchNumber()
            var projectId = _nextProjectId()
            var owner = (creator && String(creator).length > 0) ? String(creator) : String(currentUser)

            _projects.push({
                id: projectId,
                name: projectName,
                batchNo: batchNo,
                detectionType: detectionType ? String(detectionType) : "",
                creator: owner,
                methodId: methodId ? String(methodId) : "",
                methodName: methodName ? String(methodName) : "",
                methodVersion: methodVersion ? String(methodVersion) : "",
                methodFilePath: methodFilePath ? String(methodFilePath) : ""
            })

            lastError = ""
            return batchNo
        }

        function openProject(projectId) {
            var key = projectId ? String(projectId) : ""
            for (var i = 0; i < _projects.length; ++i) {
                var row = _projects[i]
                if (String(row.id) === key)
                    return row
            }
            return null
        }

        function projectRootAbsolutePath(projectId) {
            var key = projectId ? String(projectId) : ""
            if (key.length === 0)
                return String(projectsRoot)
            return String(projectsRoot) + "/" + key
        }

        Component.onCompleted: refresh()
    }

    FolderDialog {
        id: rootFolderDialog
        title: qsTr("选择项目根目录")
        onAccepted: {
            const p = localFile(rootFolderDialog.selectedFolder)
            if (p.length > 0) {
                rootField.text = p
                pm.projectsRoot = p
                if (typeof hostSession !== "undefined" && hostSession)
                    hostSession.setProjectsRoot(p)
            }
        }
    }

    Qqc.Dialog {
        id: newProjectDialog
        title: qsTr("新建项目")
        modal: true
        anchors.centerIn: Overlay.overlay
        width: Math.min(520, ApplicationWindow.window ? ApplicationWindow.window.width * 0.9 : 520)
        standardButtons: Qqc.Dialog.Close

        ColumnLayout {
            width: parent.width
            spacing: Theme.spacingS
            Qqc.Label {
                visible: pm.lastError.length > 0
                text: pm.lastError.length > 0 ? qsTr("错误：%1").arg(pm.lastError) : ""
                wrapMode: Text.WordWrap
                font.pixelSize: Theme.fontSizeCaption
                color: Theme.errorColor
                Layout.fillWidth: true
            }
            Qqc.Label {
                text: qsTr("项目根目录")
                font.pixelSize: Theme.fontSizeCaption
                color: Theme.textSecondary
            }
            RowLayout {
                Layout.fillWidth: true
                FigmaTextField {
                    id: rootField
                    Layout.fillWidth: true
                    text: pm.projectsRoot
                    font.pixelSize: Theme.fontSizeSmall
                    onEditingFinished: {
                        var t = text.trim()
                        pm.projectsRoot = t
                        if (typeof hostSession !== "undefined" && hostSession)
                            hostSession.setProjectsRoot(t)
                    }
                }
                FigmaButton {
                    text: qsTr("浏览…")
                    onClicked: rootFolderDialog.open()
                }
            }
            GridLayout {
                columns: 2
                rowSpacing: Theme.spacingXS
                columnSpacing: Theme.spacingM
                Qqc.Label {
                    text: qsTr("项目名称")
                    font.pixelSize: Theme.fontSizeCaption
                }
                FigmaTextField {
                    id: fName
                    Layout.fillWidth: true
                    font.pixelSize: Theme.fontSizeSmall
                }
                Qqc.Label {
                    text: qsTr("检测类型（如 MRM）")
                    font.pixelSize: Theme.fontSizeCaption
                }
                FigmaTextField {
                    id: fDet
                    Layout.fillWidth: true
                    font.pixelSize: Theme.fontSizeSmall
                }
                Qqc.Label {
                    text: qsTr("创建人")
                    font.pixelSize: Theme.fontSizeCaption
                }
                FigmaTextField {
                    id: fCreator
                    Layout.fillWidth: true
                    font.pixelSize: Theme.fontSizeSmall
                }
                Qqc.Label {
                    text: qsTr("方法 ID")
                    font.pixelSize: Theme.fontSizeCaption
                }
                FigmaTextField {
                    id: fMid
                    Layout.fillWidth: true
                    font.pixelSize: Theme.fontSizeSmall
                }
                Qqc.Label {
                    text: qsTr("方法名称")
                    font.pixelSize: Theme.fontSizeCaption
                }
                FigmaTextField {
                    id: fMname
                    Layout.fillWidth: true
                    font.pixelSize: Theme.fontSizeSmall
                }
                Qqc.Label {
                    text: qsTr("方法版本")
                    font.pixelSize: Theme.fontSizeCaption
                }
                FigmaTextField {
                    id: fMver
                    Layout.fillWidth: true
                    font.pixelSize: Theme.fontSizeSmall
                }
                Qqc.Label {
                    text: qsTr("方法文件路径（可选）")
                    font.pixelSize: Theme.fontSizeCaption
                }
                FigmaTextField {
                    id: fMpath
                    Layout.fillWidth: true
                    font.pixelSize: Theme.fontSizeSmall
                    placeholderText: qsTr("已保存方法路径")
                }
            }
            RowLayout {
                FigmaButton {
                    text: qsTr("预览批次号")
                    onClicked: batchPreview.text = pm.generateBatchNumber()
                }
                FigmaButton {
                    text: qsTr("立即保存当前配置")
                    onClicked: {
                        pm.saveUiDefaults({
                                              projectsRoot: rootField.text.trim(),
                                              detectionType: fDet.text,
                                              creator: fCreator.text,
                                              methodId: fMid.text,
                                              methodName: fMname.text,
                                              methodVersion: fMver.text,
                                              methodFilePath: fMpath.text
                                          })
                    }
                }
                Qqc.Label {
                    id: batchPreview
                    font.pixelSize: Theme.fontSizeCaption
                    color: Theme.textSecondary
                }
            }
            FigmaCheckBox {
                id: saveAsDefaultConfig
                text: qsTr("将当前新建配置设为默认")
                checked: false
                font.pixelSize: Theme.fontSizeCaption
            }
            FigmaButton {
                text: qsTr("创建项目")
                onClicked: {
                    if (saveAsDefaultConfig.checked) {
                        pm.saveUiDefaults({
                                              projectsRoot: rootField.text.trim(),
                                              detectionType: fDet.text,
                                              creator: fCreator.text,
                                              methodId: fMid.text,
                                              methodName: fMname.text,
                                              methodVersion: fMver.text,
                                              methodFilePath: fMpath.text
                                          })
                    }
                    const b = pm.createProject(fName.text, fDet.text, fCreator.text, fMid.text, fMname.text, fMver.text, fMpath.text)
                    if (b.length > 0) {
                        finishAfterCreate(b)
                        newProjectDialog.close()
                    }
                }
            }
        }
    }
}
