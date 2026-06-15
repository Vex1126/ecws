import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.ExperimentsSeq 1.0
import Ms.MethodLibrary 1.0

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
        target: typeof databaseManager !== "undefined" ? databaseManager : null
        function onSessionChanged() { root.refreshActiveDevice() }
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

    Flickable {
        id: flick
        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: contentColumn.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        Column {
            id: contentColumn
            width: Math.min(flick.width - 48, 1400)
            x: Math.max(24, (flick.width - width) / 2)
            topPadding: 24
            bottomPadding: 24
            spacing: 24

            // ── 头部：返回 + 标题（gap-3，与全局设置/方法库一致）──
            RowLayout {
                width: parent.width
                spacing: 0

                RowLayout {
                    spacing: 12

                    Rectangle {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.preferredWidth: 36
                        Layout.preferredHeight: 36
                        radius: 8
                        color: backMouse.containsMouse ? "#F0F0F0" : "#FAFAFA"
                        SVG {
                            anchors.centerIn: parent
                            width: 20
                            height: 20
                            iconName: "chevronLeft"
                            iconColor: "#1D2129"
                            strokeWidth: 1.5
                        }
                        MouseArea {
                            id: backMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.backRequested()
                        }
                    }

                    ColumnLayout {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 2

                        Label {
                            padding: 0
                            text: qsTr("实验序列管理")
                            font.pixelSize: 18
                            font.weight: Font.Medium
                            color: "#1D2129"
                        }
                        Label {
                            padding: 0
                            text: qsTr("可视化构建复杂实验序列 - 支持循环、跳转、条件联动")
                            font.pixelSize: 14
                            color: "#86909C"
                        }
                    }
                }
            }

            Label {
                width: parent.width
                text: root.activeDeviceChannelText
                font.pixelSize: 13
                color: "#86909C"
                wrapMode: Text.WordWrap
            }

            EsChannelGrid {
                width: parent.width
                activeChannel: ExperimentSequenceStore.activeChannel
                availableChannels: ExperimentSequenceStore.availableChannels
                totalChannels: ExperimentSequenceStore.totalChannels
                onChannelSelected: function(ch) { ExperimentSequenceStore.activeChannel = ch }
            }

            // ── 主内容 3:9 ──
            Row {
                width: parent.width
                spacing: 24

                EsSequenceListPanel {
                    id: seqPanel
                    width: Math.max(260, parent.width * 0.25)
                    height: Math.max(seqPanel.implicitHeight, stepPanel.implicitHeight)
                    activeChannel: ExperimentSequenceStore.activeChannel
                    selectedSequenceId: ExperimentSequenceStore.selectedSequenceId
                    sequences: ExperimentSequenceStore.currentChannelSequences
                    maxSequences: ExperimentSequenceStore.maxSequencesPerChannel
                    onCreateRequested: {
                        createDialog.defaultName = qsTr("新序列 %1").arg(ExperimentSequenceStore.currentChannelSequences.length + 1)
                        createDialog.open()
                    }
                    onSequenceSelected: function(id) { ExperimentSequenceStore.selectSequence(id) }
                }

                Rectangle {
                    id: stepPanel
                    width: parent.width - seqPanel.width - 24
                    implicitHeight: stepPanelCol.implicitHeight + 40
                    radius: 8
                    color: "#FFFFFF"
                    border.width: 1
                    border.color: "#E8E8E8"

                    ColumnLayout {
                        id: stepPanelCol
                        anchors.fill: parent
                        anchors.margins: 20
                        spacing: 16

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            TextField {
                                visible: root.isEditingName
                                Layout.fillWidth: true
                                text: root.editingName
                                font.pixelSize: 16
                                font.weight: Font.Medium
                                onTextChanged: root.editingName = text
                                onAccepted: root.saveEditName()
                                onEditingFinished: root.saveEditName()
                                background: Rectangle { radius: 8; border.width: 1; border.color: Theme.inesaPrimaryBlue; color: "#FFFFFF" }
                            }

                            Label {
                                visible: !root.isEditingName
                                text: Object.keys(root.selectedSequence).length
                                      ? String(root.selectedSequence.name || "")
                                      : qsTr("请选择序列")
                                font.pixelSize: 16
                                font.weight: Font.Medium
                                color: "#1D2129"
                                MouseArea {
                                    anchors.fill: parent
                                    enabled: Object.keys(root.selectedSequence).length && !root.sequenceLocked
                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onDoubleClicked: root.startEditName()
                                }
                            }

                            Rectangle {
                                visible: root.sequenceLocked
                                radius: 6
                                color: "#33FF7D00"
                                border.width: 1
                                border.color: "#4DFF7D00"
                                Layout.preferredHeight: 24
                                Layout.preferredWidth: lockedTag.implicitWidth + 16
                                Label {
                                    id: lockedTag
                                    anchors.centerIn: parent
                                    text: qsTr("已锁定")
                                    font.pixelSize: 12
                                    color: "#FF7D00"
                                }
                            }

                            Rectangle {
                                visible: Object.keys(root.selectedSequence).length && !root.sequenceLocked && !root.sequenceRunning
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 32
                                radius: 8
                                color: paramMouse.containsMouse ? "#F5F5F5" : "transparent"
                                SVG { anchors.centerIn: parent; width: 16; height: 16; iconName: "settings"; iconColor: "#86909C" }
                                MouseArea {
                                    id: paramMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: {
                                        paramsDialog.sequenceName = String(root.selectedSequence.name || "")
                                        paramsDialog.parameters = root.selectedSequence.parameters || ExperimentSequenceStore.defaultParameters()
                                        paramsDialog.open()
                                    }
                                }
                            }

                            Item { Layout.fillWidth: true }

                            Rectangle {
                                visible: Object.keys(root.selectedSequence).length && !root.sequenceLocked
                                Layout.preferredWidth: addStepRow.implicitWidth + 24
                                Layout.preferredHeight: 32
                                radius: 8
                                color: addStepMouse.containsMouse ? "#1A5A93" : Theme.inesaPrimaryBlue
                                Row {
                                    id: addStepRow
                                    anchors.centerIn: parent
                                    spacing: 8
                                    SVG { anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; iconName: "plus"; iconColor: "#FFFFFF" }
                                    Label { anchors.verticalCenter: parent.verticalCenter; text: qsTr("添加步骤"); font.pixelSize: 13; color: "#FFFFFF" }
                                }
                                MouseArea {
                                    id: addStepMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: addStepDialog.open()
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Label {
                                visible: !Object.keys(root.selectedSequence).length
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: qsTr("从左侧选择一个序列")
                                font.pixelSize: 14
                                color: "#86909C"
                                topPadding: 48
                                bottomPadding: 48
                            }

                            Rectangle {
                                visible: Object.keys(root.selectedSequence).length && root.selectedSteps.length === 0
                                Layout.fillWidth: true
                                Layout.preferredHeight: 180
                                radius: 8
                                color: "transparent"
                                border.width: 1
                                border.color: "#E8E8E8"
                                ColumnLayout {
                                    anchors.centerIn: parent
                                    spacing: 12
                                    SVG { Layout.alignment: Qt.AlignHCenter; width: 48; height: 48; iconName: "flaskConical"; iconColor: "#86909C"; opacity: 0.3 }
                                    Label { text: qsTr('暂无步骤，点击"添加步骤"开始构建'); font.pixelSize: 14; color: "#86909C" }
                                }
                            }

                            Repeater {
                                model: root.selectedSteps
                                EsStepRow {
                                    Layout.fillWidth: true
                                    step: modelData
                                    locked: root.sequenceLocked
                                    stepIndex: index
                                    stepCount: root.selectedSteps.length
                                    onMoveUpRequested: ExperimentSequenceStore.moveStep(String(modelData.id), "up")
                                    onMoveDownRequested: ExperimentSequenceStore.moveStep(String(modelData.id), "down")
                                    onEditRequested: {
                                        root.editingStep = modelData
                                        var methodId = String(modelData.methodId || "")
                                        if (String(modelData.type || "") === "method" && !root.isSpecialSequenceMethod(methodId)) {
                                            var method = MethodLibraryStore.methodById(methodId)
                                            methodStepEditor.openForSequenceStep(method, modelData.config || {})
                                        } else {
                                            editStepDialog.step = modelData
                                            editStepDialog.open()
                                        }
                                    }
                                    onDeleteRequested: ExperimentSequenceStore.deleteStep(String(modelData.id))
                                }
                            }
                        }

                        EsInfoTip {
                            Layout.fillWidth: true
                            visible: Object.keys(root.selectedSequence).length && root.selectedSteps.length > 0
                            text: qsTr("删除/移动步骤后Ns编号会自动重排，Loop跳转目标需手动检查调整")
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 1
                            visible: Object.keys(root.selectedSequence).length
                            color: "#E8E8E8"
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: Object.keys(root.selectedSequence).length
                            spacing: 12
                            Item { Layout.fillWidth: true }

                            Rectangle {
                                visible: ExperimentSequenceStore.canUnlock
                                Layout.preferredWidth: unlockRow.implicitWidth + 32
                                Layout.preferredHeight: 36
                                radius: 8
                                color: unlockMouse.containsMouse ? "#F5F5F5" : "#FFFFFF"
                                border.width: 1
                                border.color: "#E8E8E8"
                                Row {
                                    id: unlockRow
                                    anchors.centerIn: parent
                                    spacing: 8
                                    SVG { anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; iconName: "refresh"; iconColor: "#1D2129" }
                                    Label { anchors.verticalCenter: parent.verticalCenter; text: qsTr("解除锁定"); font.pixelSize: 14; color: "#1D2129" }
                                }
                                MouseArea { id: unlockMouse; anchors.fill: parent; hoverEnabled: true; onClicked: ExperimentSequenceStore.toggleLock() }
                            }

                            Rectangle {
                                visible: ExperimentSequenceStore.canLock
                                Layout.preferredWidth: lockRow.implicitWidth + 32
                                Layout.preferredHeight: 36
                                radius: 8
                                color: lockMouse.containsMouse ? "#E69900" : "#FF7D00"
                                Row {
                                    id: lockRow
                                    anchors.centerIn: parent
                                    spacing: 8
                                    SVG { anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; iconName: "lock"; iconColor: "#FFFFFF" }
                                    Label { anchors.verticalCenter: parent.verticalCenter; text: qsTr("锁定序列"); font.pixelSize: 14; color: "#FFFFFF" }
                                }
                                MouseArea { id: lockMouse; anchors.fill: parent; hoverEnabled: true; onClicked: ExperimentSequenceStore.toggleLock() }
                            }

                            Rectangle {
                                visible: root.sequenceRunning
                                Layout.preferredWidth: stopRow.implicitWidth + 32
                                Layout.preferredHeight: 36
                                radius: 8
                                color: stopMouse.containsMouse ? "#D93636" : "#F53F3F"
                                Row {
                                    id: stopRow
                                    anchors.centerIn: parent
                                    spacing: 8
                                    SVG { anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; iconName: "windowMaximize"; iconColor: "#FFFFFF" }
                                    Label { anchors.verticalCenter: parent.verticalCenter; text: qsTr("停止执行"); font.pixelSize: 14; color: "#FFFFFF" }
                                }
                                MouseArea { id: stopMouse; anchors.fill: parent; hoverEnabled: true; onClicked: {
                                    root.dispatchWorkstationStop()
                                    ExperimentSequenceStore.stop()
                                } }
                            }

                            Rectangle {
                                visible: !root.sequenceRunning
                                Layout.preferredWidth: runRow.implicitWidth + 32
                                Layout.preferredHeight: 36
                                radius: 8
                                color: ExperimentSequenceStore.canExecute
                                       ? (runMouse.containsMouse ? "#1A5A93" : Theme.inesaPrimaryBlue)
                                       : "#F5F5F5"
                                Row {
                                    id: runRow
                                    anchors.centerIn: parent
                                    spacing: 8
                                    SVG {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 16
                                        height: 16
                                        iconName: "play"
                                        iconColor: ExperimentSequenceStore.canExecute ? "#FFFFFF" : "#86909C"
                                    }
                                    Label {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: qsTr("执行序列")
                                        font.pixelSize: 14
                                        color: ExperimentSequenceStore.canExecute ? "#FFFFFF" : "#86909C"
                                    }
                                }
                                MouseArea {
                                    id: runMouse
                                    anchors.fill: parent
                                    hoverEnabled: ExperimentSequenceStore.canExecute
                                    enabled: ExperimentSequenceStore.canExecute
                                    onClicked: {
                                        if (!root.dispatchWorkstationStart()) {
                                            console.warn("[ExperimentsSeq] workstation Start dispatch failed; running sequence locally")
                                        }
                                        ExperimentSequenceStore.execute()
                                    }
                                }
                            }
                        }
                    }
                }
            }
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
