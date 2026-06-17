import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.RealtimeMonitor 1.0
import Ms.ExperimentsSeq 1.0

/**
 * 实时监控主视图 — 布局与交互对齐 RealtimeMonitor.tsx。
 */
Item {
    id: root

    signal backRequested()
    signal goToSequenceRequested(int channelId)

    property var channels: RealtimeMonitorStore.monitorChannels
    property int activeChannel: RealtimeMonitorStore.activeChannel
    readonly property var channelState: root.channelById(root.activeChannel)
    property string selectedStepId: ""
    property var chartData: []
    property bool paramPanelOpen: true
    property var equipmentConn: null
    property bool useDemoData: false

    readonly property bool isActive: {
        if (!channelState)
            return false
        return channelState.isRunning === true || channelState.isError === true
    }

    readonly property var selectedStep: root.stepById(root.selectedStepId)

    readonly property var chartSettings: RealtimeMonitorStore.chartSettings
    readonly property int chartHeight: Math.round(260 * Number(chartSettings.zoom || 1))

    property int _mockTick: 0

    function channelById(id) {
        for (var i = 0; i < channels.length; ++i) {
            if (Number(channels[i].channelId) === id)
                return channels[i]
        }
        return ({
            channelId: id,
            sequenceName: "",
            steps: [],
            currentStepIndex: 0,
            isRunning: false,
            isPaused: false,
            isError: false,
            errorMsg: ""
        })
    }

    function stepById(stepId) {
        if (!stepId || !channelState || !channelState.steps)
            return null
        var steps = channelState.steps
        for (var i = 0; i < steps.length; ++i) {
            if (String(steps[i].id) === String(stepId))
                return steps[i]
        }
        return null
    }

    function syncSelectedStep() {
        var ch = channelState
        if ((ch.isRunning || ch.isError) && ch.steps && ch.steps.length) {
            var idx = Number(ch.currentStepIndex || 0)
            var step = ch.steps[Math.min(idx, ch.steps.length - 1)]
            root.selectedStepId = step ? String(step.id || "") : ""
        } else {
            root.selectedStepId = ""
        }
    }

    function mockPoint() {
        var t = _mockTick++
        return {
            t: t,
            current: Number((Math.sin(t * 0.25) * 60 + (Math.random() - 0.5) * 10).toFixed(3)),
            voltage: Number((Math.cos(t * 0.12) * 0.35 + (Math.random() - 0.5) * 0.04).toFixed(4))
        }
    }

    function initChartData() {
        var pts = []
        for (var i = 0; i < 40; ++i)
            pts.push(mockPoint())
        chartData = pts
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

    function dispatchWorkstationPause() {
        var conn = resolveEquipmentConn()
        if (conn && conn.workstationPause)
            conn.workstationPause(5000)
    }

    function dispatchWorkstationStart() {
        var conn = resolveEquipmentConn()
        if (conn && conn.workstationStart)
            conn.workstationStart(5000)
    }

    function dispatchWorkstationStop() {
        var conn = resolveEquipmentConn()
        if (conn && conn.workstationStop)
            conn.workstationStop(5000)
    }

    function refreshMonitorChannels() {
        var raw = ExperimentSequenceStore.allMonitorChannels()
        var hasRunning = false
        for (var i = 0; i < raw.length; ++i) {
            if (raw[i].isRunning === true) {
                hasRunning = true
                break
            }
        }
        if (hasRunning) {
            useDemoData = false
            RealtimeMonitorStore.setMonitorChannels(raw)
            return
        }
        if (!useDemoData)
            RealtimeMonitorStore.setMonitorChannels(raw)
    }

    function pauseActiveChannel() {
        dispatchWorkstationPause()
        ExperimentSequenceStore.pauseChannel(root.activeChannel)
        RealtimeMonitorStore.addLog(root.activeChannel, qsTr("序列已暂停"))
    }

    function resumeActiveChannel() {
        dispatchWorkstationStart()
        ExperimentSequenceStore.resumeChannel(root.activeChannel)
        RealtimeMonitorStore.addLog(root.activeChannel, qsTr("序列已恢复运行"))
    }

    function stopActiveChannel() {
        dispatchWorkstationStop()
        ExperimentSequenceStore.stopChannel(root.activeChannel)
        RealtimeMonitorStore.addLog(root.activeChannel, qsTr("序列已终止"))
        root.selectedStepId = ""
    }

    function openStopConfirmDialog() {
        stopConfirmDialog.channelNumber = root.activeChannel + 1
        stopConfirmDialog.open()
    }

    function onChannelSwitched() {
        syncSelectedStep()
        initChartData()
    }

    Connections {
        target: RealtimeMonitorStore
        function onMonitorDataChanged() { root.syncSelectedStep() }
        function onActiveChannelChanged() { root.onChannelSwitched() }
    }

    Connections {
        target: ExperimentSequenceStore
        function onMonitorDataChanged() {
            root.refreshMonitorChannels()
            root.syncSelectedStep()
        }
        function onRunningSequencesChanged() { root.refreshMonitorChannels() }
        function onChannelDataChanged() { root.refreshMonitorChannels() }
    }

    Timer {
        id: chartTimer
        interval: 600
        repeat: true
        running: root.isActive && channelState.isPaused !== true
        onTriggered: {
            var pts = root.chartData.slice()
            pts.push(root.mockPoint())
            if (pts.length > 120)
                pts = pts.slice(pts.length - 120)
            root.chartData = pts
        }
    }

    Component.onCompleted: {
        initChartData()
        if (ExperimentSequenceStore.runningSequences.length > 0) {
            refreshMonitorChannels()
        } else {
            RealtimeMonitorStore.seedDemoLogs()
            useDemoData = true
        }
        syncSelectedStep()
        var hostRoot = ApplicationWindow.window ? ApplicationWindow.window.contentItem : null
        equipmentConn = findObjectByName(hostRoot, "globalEquipmentConn")
    }

    onChannelStateChanged: syncSelectedStep()

    ColumnLayout {
        anchors.fill: parent
        spacing: 0
        clip: true

        // ── 通道 Tab ──
        RmChannelTabBar {
            host: root
        }

        // ── 主体区域 ──
        StackLayout {
            id: mainBodyStack
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0
            currentIndex: root.isActive ? 1 : 0

            onCurrentIndexChanged: {
                if (currentIndex === 0)
                    root.selectedStepId = ""
            }

            RmEmptyStatePanel {
                host: root
            }

            RmActiveRunLayout {
                host: root
            }
        }

        // ── 底部状态栏 ──
        RmStatusLogBar {
            host: root
        }
    }

    RmStopConfirmDialog {
        id: stopConfirmDialog
        host: root
        parent: Overlay.overlay
        onTerminateRequested: root.stopActiveChannel()
    }
}
