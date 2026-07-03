import QtQuick

Item {
    id: heavyPlotLogic

    required property var host
    visible: false
    width: 0
    height: 0

    function heavyLog(msg) {
        console.warn("[EIS heavy]", msg)
    }

    function beginShowHeavyPlots() {
        heavyLog("1 begin — dataRows=" + (host.dataRows ? host.dataRows.length : 0)
                 + " fitRows=" + (host.fitRows ? host.fitRows.length : 0)
                 + " cdc=" + host.circuitPreviewCdcText)
        heavyEnableDeferTimer.stop()
        heavyPlotLoaderTimer.stop()
        heavyOverlayTimer.stop()
        heavyResidualsTimer.stop()
        heavyLog("2 clearing heavy state")
        host.heavyResultsEnabled = false
        host.plotOverlayRows = []
        host.plotOverlayMarkerRows = []
        host.plotDataReady = false
        host.showResidualsTab = false
        heavyLog("3 prepareHeavyPlotsRequested (overlay cache async in workspace)")
        host.prepareHeavyPlotsRequested()
        host.refreshPlotRowCaches()
        heavyLog("4 schedule heavyEnableDeferTimer 200ms")
        heavyEnableDeferTimer.restart()
        heavyLog("5 begin done")
    }

    /** Keep plot panel mounted; suspendPaint during fit avoids Canvas repaint storms. */
    function refreshHeavyPlotsInPlace() {
        heavyLog("refreshInPlace — loader stays active overlay="
                 + (host.fitRows ? host.fitRows.length : 0))
        heavyEnableDeferTimer.stop()
        heavyPlotLoaderTimer.stop()
        heavyOverlayTimer.stop()
        heavyResidualsTimer.stop()
        if (!host.heavyResultsEnabled) {
            beginShowHeavyPlots()
            return
        }
        host.heavyResultsEnabled = true
        host.plotDataReady = true
        host.showPlotLegend = true
        host.refreshPlotRowCaches()
        host.prepareHeavyPlotsRequested()
        if (host.fitRows && host.fitRows.length > 0)
            host.plotOverlayRows = host.cappedRowsForPlot(host.fitRows)
        if (host.fitMarkerRows && host.fitMarkerRows.length > 0)
            host.plotOverlayMarkerRows = host.cappedRowsForPlot(host.fitMarkerRows)
        heavyOverlayTimer.restart()
        heavyResidualsTimer.restart()
    }

    function showHeavyPlotsAfterFit() {
        if (host.plotDataReady && host.heavyResultsEnabled)
            refreshHeavyPlotsInPlace()
        else
            beginShowHeavyPlots()
    }

    function stopHeavyPanelTimers() {
        heavyEnableDeferTimer.stop()
        heavyPlotLoaderTimer.stop()
        heavyOverlayTimer.stop()
        heavyResidualsTimer.stop()
        heavyTeardownUnloadTimer.stop()
    }

    function teardownHeavyPanel() {
        stopHeavyPanelTimers()
        host.plotDataReady = false
        host.plotOverlayRows = []
        host.plotOverlayMarkerRows = []
        host.showResidualsTab = false
        host.showPlotLegend = false
        if (host.heavyResultsEnabled)
            heavyTeardownUnloadTimer.restart()
        else
            host.heavyResultsEnabled = false
    }

    function onHeavyResultsEnabledChanged() {
        heavyLog("heavyResultsEnabled -> " + host.heavyResultsEnabled)
        if (host.heavyResultsEnabled) {
            heavyPlotLoaderTimer.restart()
            heavyOverlayTimer.stop()
            heavyResidualsTimer.stop()
        } else {
            stopHeavyPanelTimers()
            host.plotDataReady = false
            host.plotOverlayRows = []
        host.plotOverlayMarkerRows = []
            host.showResidualsTab = false
            host.showPlotLegend = false
        }
    }

    Timer {
        id: heavyEnableDeferTimer
        interval: 200
        repeat: false
        onTriggered: {
            heavyPlotLogic.heavyLog("6 heavyEnableDeferTimer — heavyResultsEnabled=true (plots)")
            heavyPlotLogic.host.heavyResultsEnabled = true
            heavyPlotLoaderTimer.restart()
        }
    }

    Timer {
        id: heavyPlotLoaderTimer
        interval: 450
        repeat: false
        onTriggered: {
            if (!heavyPlotLogic.host.heavyResultsEnabled || !heavyPlotLogic.host.hasFitResult) {
                heavyPlotLogic.heavyLog("7 heavyPlotLoaderTimer skipped enabled=" + heavyPlotLogic.host.heavyResultsEnabled)
                return
            }
            heavyPlotLogic.heavyLog("8 heavyPlotLoaderTimer — plotDataReady=true")
            heavyPlotLogic.host.plotDataReady = true
            heavyPlotLogic.host.showPlotLegend = true
            heavyOverlayTimer.restart()
            heavyResidualsTimer.restart()
        }
    }

    Timer {
        id: heavyOverlayTimer
        interval: 600
        repeat: false
        onTriggered: {
            if (!heavyPlotLogic.host.heavyResultsEnabled || !heavyPlotLogic.host.plotDataReady) {
                heavyPlotLogic.heavyLog("9 heavyOverlayTimer skipped")
                return
            }
            var n = heavyPlotLogic.host.fitRows ? heavyPlotLogic.host.fitRows.length : 0
            heavyPlotLogic.heavyLog("10 heavyOverlayTimer — assign plotOverlayRows from fitRows n=" + n)
            heavyPlotLogic.host.plotOverlayRows = heavyPlotLogic.host.cappedRowsForPlot(heavyPlotLogic.host.fitRows)
            heavyPlotLogic.host.plotOverlayMarkerRows = heavyPlotLogic.host.cappedRowsForPlot(
                        heavyPlotLogic.host.fitMarkerRows)
            heavyPlotLogic.heavyLog("11 heavyOverlayTimer done overlay n=" + heavyPlotLogic.host.plotOverlayRows.length)
        }
    }

    Timer {
        id: heavyResidualsTimer
        interval: 900
        repeat: false
        onTriggered: {
            if (heavyPlotLogic.host.heavyResultsEnabled && heavyPlotLogic.host.plotDataReady) {
                heavyPlotLogic.heavyLog("12 heavyResidualsTimer — showResidualsTab=true")
                heavyPlotLogic.host.showResidualsTab = true
            }
        }
    }

    Timer {
        id: heavyTeardownUnloadTimer
        interval: 80
        repeat: false
        onTriggered: {
            heavyPlotLogic.heavyLog("heavyTeardownUnloadTimer — heavyResultsEnabled=false")
            heavyPlotLogic.host.heavyResultsEnabled = false
        }
    }
}
