import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.RealtimeMonitor 1.0

Item {
    id: root
    implicitHeight: plotColumn.implicitHeight
    implicitWidth: plotColumn.implicitWidth

    property var host
    property var channelState: ({})
    property int currentStepIndex: 0

    readonly property var currentStep: {
        var steps = channelState.steps || []
        if (currentStepIndex >= 0 && currentStepIndex < steps.length)
            return steps[currentStepIndex]
        return null
    }
    readonly property var chartData: host ? (host.chartData || []) : []
    readonly property var chartSettings: host ? host.chartSettings : ({})
    readonly property int chartHeight: host ? host.chartHeight : 260
    readonly property bool isRunning: channelState.isRunning === true
    readonly property bool isPaused: channelState.isPaused === true
    readonly property bool isActive: isRunning || channelState.isError === true

    readonly property var cvParams: ({
        scanRate: 50,
        ei: -0.28,
        ev1: 0.60,
        ev2: -0.28,
        segments: 4,
        sampleInterval: 0.05,
        iRResistance: 12.6,
        iRPercent: 85
    })

    property string viewMode: "It"
    property bool compensated: true
    property bool lockAxis: false
    property real lockedYMin: NaN
    property real lockedYMax: NaN
    property bool showHistory: false
    property string snapNote: ""

    function isSweepMethod(step) {
        if (!step)
            return false
        var id = String(step.methodId || "")
        return id === "SYS-001" || id === "SYS-002" || id === "SYS-003"
    }

    readonly property bool sweep: isSweepMethod(currentStep)
    readonly property string plotTitle: sweep
        ? (viewMode === "IE" ? qsTr("I–E 在线视图") : qsTr("I–t 在线视图"))
        : qsTr("I–t 在线视图")

    readonly property var latestPoint: chartData.length ? chartData[chartData.length - 1] : null

    readonly property var peaks: {
        var pts = chartData
        var pa = null
        var pc = null
        for (var i = 0; i < pts.length; ++i) {
            if (!pa || Number(pts[i].current) > Number(pa.current))
                pa = pts[i]
            if (!pc || Number(pts[i].current) < Number(pc.current))
                pc = pts[i]
        }
        return { pa: pa, pc: pc }
    }

    function flash(msg) {
        snapNote = msg
        snapTimer.restart()
    }

    function toggleLockAxis() {
        if (!lockAxis && chartData.length) {
            var min = chartData[0].current
            var max = min
            for (var i = 1; i < chartData.length; ++i) {
                min = Math.min(min, Number(chartData[i].current))
                max = Math.max(max, Number(chartData[i].current))
            }
            var pad = Math.max((max - min) * 0.12, 8)
            lockedYMin = Math.floor(min - pad)
            lockedYMax = Math.ceil(max + pad)
        }
        lockAxis = !lockAxis
    }

    function repositionSettingsPanel() {
        var pos = plotToolbar.styleButton.mapToItem(root, 0, 0)
        chartSettingsPanel.x = pos.x + plotToolbar.styleButton.width - chartSettingsPanel.width
        chartSettingsPanel.y = pos.y + plotToolbar.styleButton.height + 8
    }

    onCurrentStepIndexChanged: viewMode = root.sweep ? "IE" : "It"
    onChannelStateChanged: plotToolbar.closeSettings()
    Component.onCompleted: viewMode = root.sweep ? "IE" : "It"

    Timer {
        id: snapTimer
        interval: 1800
        onTriggered: root.snapNote = ""
    }

    ColumnLayout {
        id: plotColumn
        anchors.fill: parent
        spacing: 0

        RmOnlinePlotToolbar {
            id: plotToolbar
            Layout.fillWidth: true
            plotTitle: root.plotTitle
            isActive: root.isActive
            isPaused: root.isPaused
            sweep: root.sweep
            viewMode: root.viewMode
            compensated: root.compensated
            lockAxis: root.lockAxis
            showHistory: root.showHistory
            chartSettings: root.chartSettings
            onViewModeRequested: function(mode) { root.viewMode = mode }
            onCompensatedToggled: root.compensated = !root.compensated
            onLockAxisToggled: root.toggleLockAxis()
            onShowHistoryToggled: root.showHistory = !root.showHistory
            onScreenshotRequested: root.flash(qsTr("已复制图表到剪贴板"))
            onShowSettingsChanged: {
                if (plotToolbar.showSettings)
                    root.repositionSettingsPanel()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0
            spacing: 0
            clip: true

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 0
                clip: true

                Rectangle {
                    anchors.fill: parent
                    color: chartSettings.darkBg === true ? "#0D1117" : RmDialogTheme.cardBg
                }

                Rectangle {
                    visible: root.snapNote.length > 0
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: 12
                    z: 20
                    radius: 8
                    color: RmDialogTheme.fgColor
                    implicitWidth: snapLabel.implicitWidth + 24
                    implicitHeight: snapLabel.implicitHeight + 16
                    Label {
                        id: snapLabel
                        anchors.centerIn: parent
                        text: root.snapNote
                        font.pixelSize: 12
                        color: "#FFFFFF"
                    }
                }

                RmLineChart {
                    id: lineChart
                    anchors.fill: parent
                    anchors.margins: 16
                    dataPoints: root.chartData
                    showGrid: chartSettings.showGrid !== false
                    darkBg: chartSettings.darkBg === true
                    fontSize: Number(chartSettings.fontSize || 11)
                    lockYAxis: root.lockAxis
                    lockedYMin: root.lockedYMin
                    lockedYMax: root.lockedYMax
                }

                Label {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 16
                    horizontalAlignment: Text.AlignRight
                    text: root.chartData.length + qsTr(" 采样点 · 提示：点击曲线拾取点位")
                    font.pixelSize: 10
                    color: RmDialogTheme.mutedColor
                }
            }

            Rectangle {
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                color: RmDialogTheme.borderColor
            }

            RmOnlinePlotInfoPanel {
                Layout.preferredWidth: 224
                Layout.fillHeight: true
                Layout.minimumHeight: 0
                cvParams: root.cvParams
                latestPoint: root.latestPoint
                peaks: root.peaks
                compensated: root.compensated
            }
        }
    }

    RmChartSettingsPanel {
        id: chartSettingsPanel
        visible: plotToolbar.showSettings
        z: 100
        settings: root.chartSettings
        onSettingsPatched: function(patch) { RealtimeMonitorStore.patchChartSettings(patch) }
        onCloseRequested: plotToolbar.closeSettings()
    }
}
