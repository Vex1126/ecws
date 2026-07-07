import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import ec.ExperimentsSeq 1.0
import ec.MethodLibrary 1.0

/**
 * 实验序列管理 — 对齐 doc/雷磁电化学工作站-20260609 ExperimentSequence.tsx
 */
Item {
    id: root

    signal backRequested()

    property bool isEditingName: false
    property string editingName: ""
    property var editingStep: null

    readonly property var selectedSequence: ExperimentSequenceStore.selectedSequence
    readonly property var selectedSteps: selectedSequence.steps || []
    readonly property bool sequenceLocked: selectedSequence.isLocked === true
    readonly property bool sequenceRunning: selectedSequence.isRunning === true

    property var activeDevice: ({ visible: false })
    property var equipmentConn: null

    readonly property bool activeDeviceVisible: activeDevice && activeDevice.visible === true
    readonly property string activeDeviceName: activeDeviceVisible
        ? String(activeDevice.device_name || activeDevice.name || qsTr("未知设备"))
        : qsTr("未激活")
    readonly property int deviceChannelCount: {
        if (activeDeviceVisible) {
            var count = Number(activeDevice.channel_count || activeDevice.channels || 0)
            if (count > 0)
                return count
        }
        return ExperimentSequenceStore.totalChannels
    }
    readonly property string activeDeviceChannelText: qsTr("当前激活设备：%1，支持通道数量 %2（可用 %3/%4）")
        .arg(activeDeviceName)
        .arg(deviceChannelCount)
        .arg(ExperimentSequenceStore.availableChannels)
        .arg(ExperimentSequenceStore.totalChannels)

    readonly property var specialSequenceMethodIds: ["PRE-001", "PRE-002", "ELE-001", "PER-001"]

    function isSpecialSequenceMethod(methodId) {
        return specialSequenceMethodIds.indexOf(String(methodId || "")) >= 0
    }

    function specialMethodDefaultConfig(methodId) {
        if (methodId === "PRE-001") {
            return {
                stabilityThreshold: 1,
                stabilityDuration: 30,
                maxDuration: 1800,
                filterPotential: "自动",
                filterCurrent: "自动",
                filterSignal: "自动"
            }
        }
        if (methodId === "PRE-002") {
            return {
                testE: 0,
                testEAuto: false,
                stepAmp: 0.05,
                compensationPct: 85,
                overshoot: 2,
                scope: "once",
                calcMode: "auto",
                manualRs: 10,
                rsMin: 0.5,
                rsMax: 50,
                oscillationCheck: true,
                failAction: "abort"
            }
        }
        if (methodId === "ELE-001") {
            return {
                step1V: 5, step1T: 5,
                step2V: 8, step2T: 8,
                step3V: 10, step3T: 10,
                stirring: true
            }
        }
        if (methodId === "PER-001") {
            return {
                rpm: 1000,
                rotDeposition: true,
                rotRest: true,
                rotRun: true,
                rotInterval: true
            }
        }
        return {}
    }

    function refreshActiveDevice() {
        if (typeof databaseManager === "undefined" || !databaseManager
                || typeof databaseManager.queryEcActiveDevice !== "function") {
            activeDevice = { visible: false }
            ExperimentSequenceStore.applyDeviceContext(activeDevice)
            return
        }
        activeDevice = databaseManager.queryEcActiveDevice()
        ExperimentSequenceStore.applyDeviceContext(activeDevice)
    }

    Connections {
        target: typeof userBackend !== "undefined" ? userBackend : null
        function onIsLoggedInChanged() {
            if (userBackend.isLoggedIn)
                root.refreshActiveDevice()
        }
    }

    Timer {
        interval: 15000
        repeat: true
        running: true
        onTriggered: root.refreshActiveDevice()
    }

    Component.onCompleted: {
        refreshActiveDevice()
        var hostRoot = ApplicationWindow.window ? ApplicationWindow.window.contentItem : null
        equipmentConn = findObjectByName(hostRoot, "globalEquipmentConn")
    }

    function findObjectByName(rootObj, wantedName) {
        if (!rootObj)
            return null
        if (rootObj.objectName === wantedName)
            return rootObj
        var children = rootObj.children || []
        for (var i = 0; i < children.length; ++i) {
            var found = findObjectByName(children[i], wantedName)
            if (found)
                return found
        }
        return null
    }

    function resolveEquipmentConn() {
        if (equipmentConn)
            return equipmentConn
        var hostRoot = ApplicationWindow.window ? ApplicationWindow.window.contentItem : null
        equipmentConn = findObjectByName(hostRoot, "globalEquipmentConn")
        return equipmentConn
    }

    function dispatchWorkstationStart() {
        var reqId = ""
        if (typeof daemonShell !== "undefined" && daemonShell && daemonShell.requestWorkstationStart)
            reqId = daemonShell.requestWorkstationStart(5000)
        else {
            var conn = resolveEquipmentConn()
            if (conn && conn.workstationStart)
                reqId = conn.workstationStart(5000)
        }
        if (!reqId || String(reqId).length === 0) {
            console.warn("[ExperimentsSeq] workstation Start dispatch failed: equipment connection not ready")
            return false
        }
        console.info("[ExperimentsSeq] sequence execute dispatched, requestId:", String(reqId).slice(0, 8))
        return true
    }

    function dispatchWorkstationStop() {
        var reqId = ""
        if (typeof daemonShell !== "undefined" && daemonShell && daemonShell.requestWorkstationStop)
            reqId = daemonShell.requestWorkstationStop(5000)
        else {
            var conn = resolveEquipmentConn()
            if (conn && conn.workstationStop)
                reqId = conn.workstationStop(5000)
        }
        if (!reqId || String(reqId).length === 0) {
            console.warn("[ExperimentsSeq] workstation Stop dispatch failed: equipment connection not ready")
            return false
        }
        console.info("[ExperimentsSeq] sequence stop dispatched, requestId:", String(reqId).slice(0, 8))
        return true
    }

    function startEditName() {
        if (!selectedSequence || sequenceLocked)
            return
        editingName = String(selectedSequence.name || "")
        isEditingName = true
    }

    function saveEditName() {
        if (!isEditingName)
            return
        if (editingName.trim().length > 0)
            ExperimentSequenceStore.renameSequence(editingName.trim())
        isEditingName = false
        editingName = ""
    }

    function localPathFromPickerEntry(entry) {
        if (entry === undefined || entry === null)
            return ""
        if (typeof entry === "string") {
            if (entry.indexOf("file:") === 0)
                return decodeURIComponent(entry.replace(/^file:\/\/\//, "").replace(/^file:\/\//, ""))
            return entry
        }
        if (typeof entry.toLocalFile === "function")
            return entry.toLocalFile()
        var s = entry.toString ? entry.toString() : String(entry)
        if (s.indexOf("file:") === 0)
            return decodeURIComponent(s.replace(/^file:\/\/\//, "").replace(/^file:\/\//, ""))
        return s
    }

    function openCreateSequenceDialog() {
        createDialog.defaultName = qsTr("新序列 %1").arg(ExperimentSequenceStore.currentChannelSequences.length + 1)
        createDialog.open()
    }

    function openImportSequenceDialog() {
        importSequenceDialog.open()
    }

    function openAddStepDialog() {
        addStepDialog.open()
    }

    function openParametersDialog() {
        paramsDialog.sequenceName = String(selectedSequence.name || "")
        paramsDialog.parameters = selectedSequence.parameters || ExperimentSequenceStore.defaultParameters()
        paramsDialog.open()
    }

    function openExportDialog() {
        if (!Object.keys(selectedSequence).length)
            return
        exportDialog.defaultName = String(selectedSequence.name || "")
        exportDialog.open()
    }

    function printSelectedSequence() {
        var err = ExperimentSequenceStore.printSelectedSequence()
        if (err && err.length > 0)
            console.warn("[ExperimentsSeq]", err)
    }

    function beginEditStep(step) {
        editingStep = step
        var methodId = String(step.methodId || "")
        if (String(step.type || "") === "method" && !isSpecialSequenceMethod(methodId)) {
            var method = MethodLibraryStore.methodById(methodId)
            methodStepEditor.openForSequenceStep(method, step.config || {})
        } else {
            editStepDialog.step = step
            editStepDialog.open()
        }
    }

    Flickable {
        id: flick
        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: contentColumn.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        EsMainViewContent {
            id: contentColumn
            host: root
            flick: flick
        }
    }

    EsCreateSequenceDialog {
        id: createDialog
        parent: Overlay.overlay
        channelLabel: String(ExperimentSequenceStore.activeChannel + 1)
        onConfirmed: function(name, copySourceId) {
            if (!ExperimentSequenceStore.createSequence(name, copySourceId || ""))
                console.warn("[ExperimentsSeq] create sequence failed")
        }
    }

    EsExportSequenceDialog {
        id: exportDialog
        parent: Overlay.overlay
        onConfirmed: function(fileName) {
            var err = ExperimentSequenceStore.exportSelectedSequenceToFile(fileName)
            if (err && err.length > 0)
                console.warn("[ExperimentsSeq]", err)
        }
    }

    FileDialog {
        id: importSequenceDialog
        title: qsTr("导入实验序列")
        fileMode: FileDialog.OpenFile
        nameFilters: [
            qsTr("实验序列 (*.lps)"),
            qsTr("JSON 文件 (*.json)")
        ]
        onAccepted: {
            if (!selectedFile)
                return
            var path = root.localPathFromPickerEntry(selectedFile)
            var err = ExperimentSequenceStore.importSequenceFromFile(path)
            if (err && err.length > 0)
                console.warn("[ExperimentsSeq]", err)
        }
    }

    EsAddStepDialog {
        id: addStepDialog
        parent: Overlay.overlay
        onModuleSelected: function(moduleId, name) {
            ExperimentSequenceStore.addStep(moduleId, "", name)
        }
        onMethodSelected: function(methodId, name) {
            if (root.isSpecialSequenceMethod(methodId)) {
                ExperimentSequenceStore.addStep("method", methodId, name, root.specialMethodDefaultConfig(methodId))
                return
            }
            var method = MethodLibraryStore.methodById(methodId)
            var nameEn = String(method.methodCode || method.nameEn || "")
            var config = {
                methodNameEn: nameEn,
                paramValues: MethodLibraryStore.defaultParamValues(methodId, nameEn)
            }
            ExperimentSequenceStore.addStep("method", methodId, name, config)
        }
    }

    MlMethodEditorDialog {
        id: methodStepEditor
        parent: Overlay.overlay
        onSaveRequested: function(params) {
            if (!root.editingStep)
                return
            var cfg = root.editingStep.config || {}
            cfg.paramValues = params
            if (!cfg.methodNameEn) {
                var method = MethodLibraryStore.methodById(String(root.editingStep.methodId || ""))
                cfg.methodNameEn = String(method.methodCode || method.nameEn || "")
            }
            ExperimentSequenceStore.updateStepConfig(String(root.editingStep.id), cfg)
            root.editingStep = null
        }
    }

    EsEditStepDialog {
        id: editStepDialog
        parent: Overlay.overlay
        onSaved: function(config) {
            if (root.editingStep)
                ExperimentSequenceStore.updateStepConfig(String(root.editingStep.id), config)
            root.editingStep = null
        }
    }

    EsParametersDialog {
        id: paramsDialog
        parent: Overlay.overlay
        onSaved: function(params) { ExperimentSequenceStore.updateParameters(params) }
    }
}
