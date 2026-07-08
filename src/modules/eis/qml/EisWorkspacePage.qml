import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.EIS 1.0

Item {
    id: root
    anchors.fill: parent

    readonly property color bgDark: EisDialogTheme.workspaceBgDark
    readonly property color panelBg: EisDialogTheme.workspacePanelBg
    readonly property color tabActive: EisDialogTheme.workspaceTabActive
    readonly property color tabInactive: EisDialogTheme.workspaceTabInactive
    readonly property color borderColor: EisDialogTheme.workspaceBorder
    readonly property color textPrimary: EisDialogTheme.workspaceTextPrimary
    readonly property color textMuted: EisDialogTheme.workspaceTextMuted

    property int currentMainTabIndex: 0
    property var _cachedDataSetSummaries: []
    property var _cachedSpectrumRows: []
    property bool _datasetCacheRefreshScheduled: false

    function handleMainTabSelected(index) {
        if (currentMainTabIndex === 1 && fittingPageLoader.item)
            EisService.applyFitSettings(fittingPageLoader.item.fitSettings)
        if (currentMainTabIndex === 2 && simulationPageLoader.item)
            EisService.applySimulationSettings(simulationPageLoader.item.simulationSettings)

        currentMainTabIndex = index
        if (index === 0)
            refreshDatasetPageCaches()
        if (index === 1) {
            refreshFitPageCaches(true)
            fitCircuitDeferTimer.restart()
            Qt.callLater(activateFitCircuitPreview)
        } else {
            fitCircuitDeferTimer.stop()
        }
        if (index === 2) {
            refreshDatasetPageCaches()
            refreshSimulationPageCaches()
            Qt.callLater(activateSimulationCircuitPreview)
        }
    }

    function refreshDatasetPageCaches() {
        if (_datasetCacheRefreshScheduled)
            return
        _datasetCacheRefreshScheduled = true
        Qt.callLater(function() {
            root._datasetCacheRefreshScheduled = false
            root._cachedDataSetSummaries = EisService.dataSetSummaries
            root._cachedSpectrumRows = EisService.spectrumRows
        })
    }

    function dataSetIndexForUuid(uuid) {
        for (var i = 0; i < dataSetSummaries.length; ++i) {
            if (dataSetSummaries[i].uuid === uuid)
                return i
        }
        return -1
    }

    function openProcessAverage() { processDialogs.openAverage() }
    function openProcessInterpolate() { processDialogs.openInterpolate() }
    function openProcessParallel() { processDialogs.openParallel() }
    function openProcessSubtract() { processDialogs.openSubtract() }
    function openProcessTogglePoints() { processDialogs.openTogglePoints() }
    function openProcessCopyMask() { processDialogs.openCopyMask() }

    Component {
        id: datasetPageComponent
        EisDatasetPage {
            theme: root
            rows: root._cachedSpectrumRows
            dataSetSummaries: root._cachedDataSetSummaries
            activeDataSetUuid: EisService.activeDataSetUuid
            busy: EisService.busy
            plotSuspended: root.currentMainTabIndex !== 0
            loadStatusMessage: EisService.lastError
            onLoadRequested: function(paths) { EisService.loadDataSetFiles(paths) }
            onDeleteRequested: function(uuid) { EisService.deleteDataSet(uuid) }
            onDataSetSelected: function(uuid) { EisService.selectDataSet(uuid) }
            onLabelEdited: function(uuid, label) { EisService.renameDataSet(uuid, label) }
            onPointMaskToggled: function(index, hidden) {
                EisService.toggleDataPoint(index, hidden)
            }
            onProcessAverageRequested: root.openProcessAverage()
            onProcessInterpolateRequested: root.openProcessInterpolate()
            onProcessParallelRequested: root.openProcessParallel()
            onProcessSubtractRequested: root.openProcessSubtract()
            onTogglePointsRequested: root.openProcessTogglePoints()
            onCopyMaskRequested: root.openProcessCopyMask()
        }
    }

    EisDataSetProcessDialogs {
        id: processDialogs
        popupParent: root
        dataSetSummaries: root._cachedDataSetSummaries
        targetUuid: EisService.activeDataSetUuid
    }

    Connections {
        target: EisService
        function onDataSetsChanged() {
            root.refreshDatasetPageCaches()
        }
    }

    property var _cachedDefaultFitSettings: ({})
    property var _cachedFitOverlayRows: []
    property var _cachedFitMarkerOverlayRows: []
    property var _cachedFitStatistics: ""
    property var _cachedFitParameterRows: []
    property int fitOutputRevision: 0
    property var _cachedFitSummaries: []
    property var _cachedActiveFitResult: ({})
    property var _cachedDataRowsForFit: []
    property var _cachedDataSetSummariesForFit: []
    property string _cachedActiveDataSetUuid: ""
    property string _cachedActiveFitUuid: ""
    property bool _cachedBusy: false
    property bool _fitCacheRefreshScheduled: false
    property var _cachedSimulationSummaries: []
    property var _cachedActiveSimulationResult: ({})
    property var _cachedSimulationRows: []
    property var _cachedSimulationMarkerRows: []
    property bool _simCacheRefreshScheduled: false

    function refreshSimulationPageCaches() {
        if (_simCacheRefreshScheduled)
            return
        _simCacheRefreshScheduled = true
        Qt.callLater(function() {
            root._simCacheRefreshScheduled = false
            root._cachedSimulationSummaries = EisService.simulationSummaries
            root._cachedActiveSimulationResult = EisService.activeSimulationResult
            var sim = root._cachedActiveSimulationResult
            var uuid = sim && sim.uuid ? String(sim.uuid) : ""
            if (uuid.length > 0) {
                root._cachedSimulationRows = EisService.spectrumRowsForSimulation(uuid)
                root._cachedSimulationMarkerRows = EisService.spectrumMarkerRowsForSimulation(uuid)
            } else {
                root._cachedSimulationRows = []
                root._cachedSimulationMarkerRows = []
            }
        })
    }

    function refreshFitPageCaches(includeOverlay) {
        if (_fitPostInProgress || _fitCacheRefreshScheduled)
            return
        _fitCacheRefreshScheduled = true
        Qt.callLater(function() {
            root._fitCacheRefreshScheduled = false
            root._cachedDataSetSummariesForFit = EisService.dataSetSummaries
            root._cachedDataRowsForFit = EisService.spectrumRows
            root._cachedFitSummaries = EisService.fitSummaries
            root._cachedActiveFitResult = EisService.activeFitResult
            root._cachedActiveDataSetUuid = EisService.activeDataSetUuid
            root._cachedActiveFitUuid = EisService.activeFitUuid
            root._cachedBusy = EisService.busy
            var fit = root._cachedActiveFitResult
            root._cachedFitStatistics = fit && fit.statisticsText ? String(fit.statisticsText) : ""
            root._cachedFitParameterRows = EisService.activeFitParameterRows()
            if (includeOverlay) {
                root._cachedFitOverlayRows = (root._cachedActiveDataSetUuid.length > 0
                        && root._cachedActiveFitUuid.length > 0)
                    ? EisService.spectrumRowsForFit(root._cachedActiveDataSetUuid, root._cachedActiveFitUuid)
                    : []
                root._cachedFitMarkerOverlayRows = (root._cachedActiveDataSetUuid.length > 0
                        && root._cachedActiveFitUuid.length > 0)
                    ? EisService.spectrumMarkerRowsForFit(root._cachedActiveDataSetUuid,
                                                          root._cachedActiveFitUuid)
                    : []
            }
        })
    }

    function refreshFitOverlayCache() {
        console.warn("[EIS heavy] workspace refreshFitOverlayCache schedule callLater")
        Qt.callLater(function() {
            console.warn("[EIS heavy] workspace overlay C++ fetch begin ds="
                         + root._cachedActiveDataSetUuid + " fit=" + root._cachedActiveFitUuid)
            var rows = (root._cachedActiveDataSetUuid.length > 0
                    && root._cachedActiveFitUuid.length > 0)
                ? EisService.spectrumRowsForFit(root._cachedActiveDataSetUuid, root._cachedActiveFitUuid)
                : []
            var markers = (root._cachedActiveDataSetUuid.length > 0
                    && root._cachedActiveFitUuid.length > 0)
                ? EisService.spectrumMarkerRowsForFit(root._cachedActiveDataSetUuid,
                                                      root._cachedActiveFitUuid)
                : []
            console.warn("[EIS heavy] workspace overlay C++ fetch done count=" + rows.length
                         + " markers=" + markers.length)
            root._cachedFitOverlayRows = rows
            root._cachedFitMarkerOverlayRows = markers
            console.warn("[EIS heavy] workspace _cachedFitOverlayRows assigned")
        })
    }

    property bool _fitPostInProgress: false
    property int _fitPostStep: 0
    function startFitResultRefresh() {
        root._fitPostInProgress = true
        root._fitPostStep = 0
        // Staged cache refresh in place — tab stays visible (no full-screen overlay).
        fitRevisionEmitTimer.stop()
        fitPostProcessTimer.restart()
    }

    Timer {
        id: fitPostProcessTimer
        interval: 150
        repeat: true
        onTriggered: {
            if (root.currentMainTabIndex !== 1) {
                root._fitPostInProgress = false
                root._fitPostStep = 0
                stop()
                return
            }
            if (root._fitPostStep === 0) {
                root._cachedActiveDataSetUuid = EisService.activeDataSetUuid
                root._cachedActiveFitUuid = EisService.activeFitUuid
                root._cachedBusy = EisService.busy
                root._fitPostStep = 1
            } else if (root._fitPostStep === 1) {
                root._cachedFitSummaries = EisService.fitSummaries
                root._cachedActiveFitResult = EisService.activeFitResult
                var fit = root._cachedActiveFitResult
                root._cachedFitStatistics = fit && fit.statisticsText ? String(fit.statisticsText) : ""
                root._fitPostStep = 2
            } else if (root._fitPostStep === 2) {
                root._cachedFitParameterRows = EisService.activeFitParameterRows()
                root._fitPostStep = 3
            } else if (root._fitPostStep === 3) {
                root._cachedDataSetSummariesForFit = EisService.dataSetSummaries
                root._cachedDataRowsForFit = EisService.spectrumRows
                root._cachedFitOverlayRows = (root._cachedActiveDataSetUuid.length > 0
                        && root._cachedActiveFitUuid.length > 0)
                    ? EisService.spectrumRowsForFit(root._cachedActiveDataSetUuid,
                                                    root._cachedActiveFitUuid)
                    : []
                root._cachedFitMarkerOverlayRows = (root._cachedActiveDataSetUuid.length > 0
                        && root._cachedActiveFitUuid.length > 0)
                    ? EisService.spectrumMarkerRowsForFit(root._cachedActiveDataSetUuid,
                                                          root._cachedActiveFitUuid)
                    : []
                root._fitPostStep = 0
                stop()
                fitRevisionEmitTimer.restart()
            }
        }
    }

    Timer {
        id: fitRevisionEmitTimer
        interval: 250
        repeat: false
        onTriggered: {
            if (root.currentMainTabIndex === 1)
                root.fitOutputRevision++
            root._fitPostInProgress = false
        }
    }

    Connections {
        target: EisService
        function onDataSetsLoaded() {
            if (root.currentMainTabIndex === 0)
                root.refreshDatasetPageCaches()
        }
        function onSpectrumRowsChanged() {
            if (EisService.busy || root._fitPostInProgress)
                return
            if (root.currentMainTabIndex === 0)
                root.refreshDatasetPageCaches()
            if (root.currentMainTabIndex === 1)
                root.refreshFitPageCaches(true)
        }
        function onActiveDataSetChanged() {
            if (root.currentMainTabIndex === 0 && !EisService.busy)
                root.refreshDatasetPageCaches()
            if (root.currentMainTabIndex === 1)
                root.refreshFitPageCaches(true)
        }
        function onDataSetsChanged() {
            if (root.currentMainTabIndex === 0 && !EisService.busy)
                root.refreshDatasetPageCaches()
        }
        // DearEIS: program.fitting perform_fit (worker) → select_fit_result via fitFinished only.
        function onActiveFitChanged() {
            if (root._fitPostInProgress)
                return
            if (root.currentMainTabIndex === 1 && !EisService.busy)
                root.refreshFitPageCaches(true)
        }
        function onBusyChanged() {
            root._cachedBusy = EisService.busy
        }
        function onFitFinished() {
            if (root.currentMainTabIndex !== 1)
                return
            console.warn("[EIS] fitFinished — staged in-place refresh (tab stays mounted)")
            root._cachedBusy = false
            root.startFitResultRefresh()
            if (fittingPageLoader.item)
                Qt.callLater(fittingPageLoader.item.refreshFitValidityMessage)
            if (EisService.autotestMode) {
                workspaceAutotest.startAfterFitCheck()
            }
        }
        function onBatchFitFinished() {
            if (fittingPageLoader.item)
                fittingPageLoader.item.localFitBusy = false
        }
        function onActiveSimulationChanged() {
            if (root.currentMainTabIndex === 2 && !EisService.busy)
                root.refreshSimulationPageCaches()
        }
        function onSimulationFinished() {
            if (root.currentMainTabIndex === 2)
                root.refreshSimulationPageCaches()
        }
    }

    function activateFitCircuitPreview() {
        if (!fittingPageLoader.item)
            return
        if (root.circuitLayoutNodeCount() > 0)
            fittingPageLoader.item.circuitPanelLoaded = true
        else
            fittingPageLoader.item.circuitPanelLoaded = false
    }

    function fitCircuitCdc() {
        if (EisService.integrationTestMode)
            return EisService.integrationTestCdc
        if (fittingPageLoader.item && fittingPageLoader.item.circuitPreviewCdcText
                && fittingPageLoader.item.circuitPreviewCdcText.length > 0)
            return fittingPageLoader.item.circuitPreviewCdcText
        var settings = EisService.pendingFitSettings()
        return settings.cdc || "R(RQ)(RQ)"
    }

    function simulationCircuitCdc() {
        if (simulationPageLoader.item && simulationPageLoader.item.circuitPreviewCdcText
                && simulationPageLoader.item.circuitPreviewCdcText.length > 0)
            return simulationPageLoader.item.circuitPreviewCdcText
        var settings = EisService.pendingSimulationSettings()
        return settings.basic_cdc || settings.cdc || "R([RW]C)"
    }

    function activateSimulationCircuitPreview() {
        if (root.currentMainTabIndex !== 2)
            return
        var cdc = simulationCircuitCdc()
        if (cdc.length > 0)
            EisService.scheduleCircuitPreviewLayout(cdc)
    }

    function scheduleWorkspacePreviewLayout() {
        var cdc = fitCircuitCdc()
        if (cdc.length > 0)
            EisService.scheduleCircuitPreviewLayout(cdc)
    }

    function circuitLayoutHasContainer() {
        var layout = EisService.circuitPreviewLayout
        if (!layout || !layout.nodes)
            return false
        for (var i = 0; i < layout.nodes.length; ++i) {
            var n = layout.nodes[i]
            var kind = n.kind || ""
            var label = n.label || ""
            if (kind === "container" || String(label).indexOf("Ctr") >= 0)
                return true
        }
        return false
    }

    function circuitLayoutNodeCount() {
        var layout = EisService.circuitPreviewLayout
        if (!layout || !layout.nodes)
            return 0
        return layout.nodes.length
    }

    function scheduleFitCircuitLayout() {
        scheduleWorkspacePreviewLayout()
    }

    function restartFitCircuitDeferTimer() {
        fitCircuitDeferTimer.restart()
    }

    Timer {
        id: fitCircuitDeferTimer
        interval: 200
        repeat: false
        onTriggered: {
            if (root.currentMainTabIndex !== 1)
                return
            console.warn("[EIS] scheduleFitCircuitLayout cdc=", fitCircuitCdc())
            scheduleFitCircuitLayout()
        }
    }

    Connections {
        target: EisService
        function onCircuitPreviewLayoutChanged() {
            if (circuitLayoutNodeCount() > 0 && fittingPageLoader.item
                    && root.currentMainTabIndex === 1)
                fittingPageLoader.item.circuitPanelLoaded = true
        }
    }

    function runPendingPerformFit(settings) {
        if (!settings)
            return
        console.warn("[EIS] runPendingPerformFit cdc=" + (settings.cdc || ""))
        if (!EisService.performFit(settings)) {
            console.warn("[EIS] performFit rejected:", EisService.lastError)
            if (fittingPageLoader.item) {
                fittingPageLoader.item.localFitBusy = false
                fittingPageLoader.item.errorMessage = String(
                            EisService.lastError || qsTr("无法启动拟合"))
            }
        }
    }

    function runPendingBatchFit(uuids) {
        if (!uuids || uuids.length === 0 || !fittingPageLoader.item)
            return
        fittingPageLoader.item.localFitBusy = true
        var settings = {
            cdc: fittingPageLoader.item.fitSettings.cdc,
            method: fittingPageLoader.item.fitSettings.method,
            weight: fittingPageLoader.item.fitSettings.weight,
            max_nfev: fittingPageLoader.item.fitSettings.max_nfev,
            timeout: fittingPageLoader.item.fitSettings.timeout
        }
        if (!EisService.performBatchFit(uuids, settings)) {
            fittingPageLoader.item.localFitBusy = false
            fittingPageLoader.item.errorMessage = String(EisService.lastError || qsTr("无法启动批量拟合"))
        }
    }

    Component.onCompleted: Qt.callLater(function() {
        if (EisService.dataSetSummaries.length === 0)
            EisService.initDemoDataSet()
        root.refreshDatasetPageCaches()
        root._cachedDefaultFitSettings = EisService.defaultFitSettings()
        root.refreshFitPageCaches(true)
    })

    Component {
        id: fittingPageComponent
        EisFittingPage {
            theme: root
            dataRows: root._cachedDataRowsForFit
            dataSetSummaries: root._cachedDataSetSummariesForFit
            fitSummaries: root._cachedFitSummaries
            activeDataSetUuid: root._cachedActiveDataSetUuid
            activeFitUuid: root._cachedActiveFitUuid
            activeFitResult: root._cachedActiveFitResult
            parameterRowsCache: root._cachedFitParameterRows
            fitOutputRevision: root.fitOutputRevision
            busy: EisService.busy
            fitRows: root._cachedFitOverlayRows
            fitMarkerRows: root._cachedFitMarkerOverlayRows
            defaultSettings: EisService.pendingFitSettings()
            fitStatistics: root._cachedFitStatistics
            onRefreshFitResultsRequested: root.startFitResultRefresh()
            onPrepareHeavyPlotsRequested: root.refreshFitOverlayCache()
            onPerformFitRequested: function(settings) {
                root.runPendingPerformFit(settings)
            }
            onBatchFitRequested: function(uuids) {
                root.runPendingBatchFit(uuids)
            }
            onApplyFitMaskRequested: function() {
                if (EisService.applyFitMaskToDataSet(EisService.activeDataSetUuid, EisService.activeFitUuid)) {
                    root.refreshDatasetPageCaches()
                    root.refreshFitPageCaches(true)
                    if (fittingPageLoader.item)
                        fittingPageLoader.item.refreshFitValidityMessage()
                } else if (fittingPageLoader.item) {
                    fittingPageLoader.item.errorMessage = String(EisService.lastError || qsTr("应用掩码失败"))
                }
            }
            onDataSetSelected: function(uuid) { EisService.selectDataSet(uuid) }
            onFitResultSelected: function(uuid) { EisService.selectFitResult(uuid) }
            onDeleteFitRequested: function(uuid) {
                EisService.deleteFitResult(uuid)
                root.refreshFitPageCaches(true)
            }
            onApplyFitSettingsRequested: function(settings) {
                EisService.applyFitSettings(settings)
                root.refreshFitPageCaches(true)
            }
            onCopyOutputRequested: function(outputIndex) {
                EisService.copyFitSimOutputToClipboard(outputIndex, true)
            }
        }
    }

    Component {
        id: simulationPageComponent
        EisSimulationPage {
            theme: root
            dataRows: root._cachedSpectrumRows
            dataSetSummaries: root._cachedDataSetSummaries
            simulationSummaries: root._cachedSimulationSummaries
            activeDataSetUuid: EisService.activeDataSetUuid
            activeSimulationResult: root._cachedActiveSimulationResult
            busy: EisService.busy
            simulationRows: root._cachedSimulationRows
            simulationMarkerRows: root._cachedSimulationMarkerRows
            defaultSettings: EisService.pendingSimulationSettings()
            onPerformSimulationRequested: function(settings) { EisService.performSimulation(settings) }
            onDataSetSelected: function(uuid) { EisService.selectDataSet(uuid) }
            onSimulationResultSelected: function(uuid) { EisService.selectSimulationResult(uuid) }
            onDeleteSimulationRequested: function(uuid) {
                EisService.deleteSimulationResult(uuid)
                root.refreshSimulationPageCaches()
            }
            onApplySimulationSettingsRequested: function(settings) {
                EisService.applySimulationSettings(settings)
            }
            onLoadSimulationAsDataSetRequested: function(uuid, noisePct) {
                if (EisService.loadSimulationAsDataSet(uuid, noisePct)) {
                    root.refreshDatasetPageCaches()
                    root.refreshSimulationPageCaches()
                }
            }
            onCopyOutputRequested: function(outputIndex) {
                EisService.copyFitSimOutputToClipboard(outputIndex, false)
            }
        }
    }

    EisWorkspaceContent {
        id: workspaceContent
        anchors.fill: parent
        host: root
        datasetPageComponent: datasetPageComponent
        fittingPageComponent: fittingPageComponent
        simulationPageComponent: simulationPageComponent
    }

    readonly property alias fittingPageLoader: workspaceContent.fittingPageLoader
    readonly property alias simulationPageLoader: workspaceContent.simulationPageLoader

    EisWorkspaceAutotest {
        id: workspaceAutotest
        host: root
    }

}
