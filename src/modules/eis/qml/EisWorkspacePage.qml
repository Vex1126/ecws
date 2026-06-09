import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.EIS 1.0
import "components" as EisComp
import "dataset" as EisDatasetMod
import "fitting" as EisFittingMod
import "simulation" as EisSimulationMod

Item {
    id: root
    anchors.fill: parent

    readonly property color bgDark: "#2a2a2a"
    readonly property color panelBg: "#333333"
    readonly property color tabActive: "#7a3838"
    readonly property color tabInactive: "#4a4a4a"
    readonly property color borderColor: "#1a1a1a"
    readonly property color textPrimary: "#f0f0f0"
    readonly property color textMuted: "#b8b8b8"

    property int currentMainTabIndex: 0
    property var _cachedDataSetSummaries: []
    property var _cachedSpectrumRows: []
    property bool _datasetCacheRefreshScheduled: false
    property bool fittingTabLoaded: false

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

    Component {
        id: datasetPageComponent
        EisDatasetMod.EisDatasetPage {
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
        }
    }

    property var _cachedDefaultFitSettings: ({})
    property var _cachedFitOverlayRows: []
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
            root._cachedSimulationRows = sim && sim.rows ? sim.rows : []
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
            console.warn("[EIS heavy] workspace overlay C++ fetch done count=" + rows.length)
            root._cachedFitOverlayRows = rows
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
            Qt.callLater(function() {
                if (root.currentMainTabIndex === 1)
                    root.fittingTabLoaded = true
            })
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
            if (EisService.autotestMode) {
                root._autotestAfterFitWaits = 0
                autotestAfterFitTimer.restart()
            }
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

    Timer {
        id: fitTabDeferTimer
        interval: 600
        repeat: false
        onTriggered: {
            if (root.currentMainTabIndex === 1)
                root.fittingTabLoaded = true
        }
    }

    function fitCircuitCdc() {
        if (EisService.integrationTestMode)
            return EisService.integrationTestCdc
        if (fittingPageLoader.item && fittingPageLoader.item.circuitPreviewCdcText
                && fittingPageLoader.item.circuitPreviewCdcText.length > 0)
            return fittingPageLoader.item.circuitPreviewCdcText
        var settings = EisService.defaultFitSettings()
        return settings.cdc || "R(RQ)(RQ)"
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
        // Keep fitting tab mounted during the worker — unloading here destroyed Canvas/Loaders
        // on the same stack as performFit and overflowed primary-host (STATUS_STACK_OVERFLOW).
        if (!EisService.performFit(settings))
            console.warn("[EIS] performFit rejected:", EisService.lastError)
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
        EisFittingMod.EisFittingPage {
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
            defaultSettings: root._cachedDefaultFitSettings
            fitStatistics: root._cachedFitStatistics
            onRefreshFitResultsRequested: root.startFitResultRefresh()
            onPrepareHeavyPlotsRequested: root.refreshFitOverlayCache()
            onPerformFitRequested: function(settings) {
                Qt.callLater(function() {
                    root.runPendingPerformFit(settings)
                })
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
        }
    }

    Component {
        id: simulationPageComponent
        EisSimulationMod.EisSimulationPage {
            theme: root
            dataRows: root._cachedSpectrumRows
            dataSetSummaries: root._cachedDataSetSummaries
            simulationSummaries: root._cachedSimulationSummaries
            activeDataSetUuid: EisService.activeDataSetUuid
            activeSimulationResult: root._cachedActiveSimulationResult
            busy: EisService.busy
            simulationRows: root._cachedSimulationRows
            defaultSettings: EisService.defaultSimulationSettings()
            onPerformSimulationRequested: function(settings) { EisService.performSimulation(settings) }
            onDataSetSelected: function(uuid) { EisService.selectDataSet(uuid) }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.inesaHomeContentBg

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 44

                EisComp.EisUnderlineTabBar {
                    anchors.fill: parent
                    anchors.leftMargin: 20
                    tabs: [qsTr("数据集"), qsTr("拟合"), qsTr("仿真")]
                    currentIndex: root.currentMainTabIndex
                    onTabClicked: function(index) {
                        root.currentMainTabIndex = index
                        if (index === 0)
                            root.refreshDatasetPageCaches()
                        if (index === 1) {
                            root.refreshFitPageCaches(true)
                            if (fittingPageLoader.item)
                                fittingPageLoader.item.circuitPanelLoaded = false
                            if (!root.fittingTabLoaded)
                                fitTabDeferTimer.restart()
                            fitCircuitDeferTimer.restart()
                        } else {
                            root.fittingTabLoaded = false
                            fitCircuitDeferTimer.stop()
                        }
                        if (index === 2) {
                            root.refreshDatasetPageCaches()
                            root.refreshSimulationPageCaches()
                        }
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Loader {
                    anchors.fill: parent
                    active: root.currentMainTabIndex === 0
                    sourceComponent: datasetPageComponent
                }

                Loader {
                    id: fittingPageLoader
                    anchors.fill: parent
                    active: root.currentMainTabIndex === 1 && root.fittingTabLoaded
                    sourceComponent: fittingPageComponent
                }

                Rectangle {
                    anchors.fill: parent
                    visible: root.currentMainTabIndex === 1 && !root.fittingTabLoaded
                    color: Theme.inesaHomeContentBg
                    z: 1

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 12

                        BusyIndicator {
                            Layout.alignment: Qt.AlignHCenter
                            running: parent.parent.visible
                        }
                        Label {
                            Layout.alignment: Qt.AlignHCenter
                            text: qsTr("正在加载拟合页面…")
                            color: Theme.textSecondary
                            font.pixelSize: 13
                        }
                    }
                }

                Loader {
                    anchors.fill: parent
                    active: root.currentMainTabIndex === 2
                    sourceComponent: simulationPageComponent
                }
            }
        }
    }

    // EC_EIS_AUTOTEST=1 — circuit layout (async) + fitting tab + performFit.
    property int _autotestStep: 0
    property int _autotestLoaderWaits: 0
    property int _autotestCircuitWaits: 0
    property int _autotestAfterFitWaits: 0

    function autotestCircuitCdc() {
        return fitCircuitCdc()
    }

    function autotestRequestCircuitLayout() {
        scheduleFitCircuitLayout()
    }

    Timer {
        id: autotestAfterFitTimer
        interval: 300
        repeat: true
        running: false
        onTriggered: {
            var nodes = root.circuitLayoutNodeCount()
            if (nodes > 0) {
                console.warn("[eis.autotest] AUTOTEST_CIRCUIT_OK afterFit nodes=" + nodes)
                console.warn("[eis.autotest] AUTOTEST_PASS fitFinished")
                stop()
                Qt.exit(0)
                return
            }
            root._autotestAfterFitWaits++
            if (root._autotestAfterFitWaits === 1 || root._autotestAfterFitWaits % 4 === 0)
                root.autotestRequestCircuitLayout()
            if (root._autotestAfterFitWaits >= 40) {
                console.warn("[eis.autotest] AUTOTEST_FAIL circuit layout after fit (nodes=0)")
                stop()
                Qt.exit(1)
            }
        }
    }

    Timer {
        id: autotestTimer
        interval: 500
        repeat: true
        running: EisService.autotestMode && !EisService.integrationTestMode
        onTriggered: {
            if (root._autotestStep === 0) {
                console.warn("[EIS autotest] init demo + caches")
                if (EisService.dataSetSummaries.length === 0)
                    EisService.initDemoDataSet()
                root.refreshDatasetPageCaches()
                root.refreshFitPageCaches(true)
                root._autotestStep = 1
            } else if (root._autotestStep === 1) {
                console.warn("[EIS autotest] switch to fitting tab (production circuit path)")
                root.currentMainTabIndex = 1
                if (!root.fittingTabLoaded)
                    fitTabDeferTimer.restart()
                fitCircuitDeferTimer.restart()
                root._autotestLoaderWaits = 0
                root._autotestCircuitWaits = 0
                root._autotestStep = 2
            } else if (root._autotestStep === 2) {
                if (!fittingPageLoader.item) {
                    root._autotestLoaderWaits++
                    console.warn("[EIS autotest] waiting for fittingPageLoader.item n=" + root._autotestLoaderWaits)
                    if (root._autotestLoaderWaits >= 24) {
                        console.warn("[eis.autotest] AUTOTEST_FAIL fitting page loader timeout")
                        stop()
                        Qt.exit(1)
                    }
                    return
                }
                var nodesUi = root.circuitLayoutNodeCount()
                if (nodesUi > 0 && fittingPageLoader.item.circuitPanelLoaded) {
                    console.warn("[eis.autotest] AUTOTEST_CIRCUIT_OK beforeFit nodes=" + nodesUi)
                    root._autotestStep = 3
                    return
                }
                root._autotestCircuitWaits++
                if (root._autotestCircuitWaits % 3 === 0)
                    scheduleFitCircuitLayout()
                if (root._autotestCircuitWaits >= 24) {
                    console.warn("[eis.autotest] AUTOTEST_FAIL circuit UI (nodes=0)")
                    stop()
                    Qt.exit(1)
                }
            } else if (root._autotestStep === 3) {
                console.warn("[EIS autotest] triggerExecuteFit")
                fittingPageLoader.item.triggerExecuteFit()
                root._autotestStep = 4
                stop()
            }
        }
    }

    // EC_EIS_INTEGRATION_TEST=1 — production circuit path + real fromCdc (no perform-fit).
    property int _integrationStep: 0
    property int _integrationWaits: 0

    Timer {
        id: integrationTestTimer
        interval: 500
        repeat: true
        running: EisService.integrationTestMode
        onTriggered: {
            if (root._integrationStep === 0) {
                console.warn("[EIS integration] init demo")
                if (EisService.dataSetSummaries.length === 0)
                    EisService.initDemoDataSet()
                root.refreshDatasetPageCaches()
                root.refreshFitPageCaches(true)
                root._integrationStep = 1
            } else if (root._integrationStep === 1) {
                console.warn("[EIS integration] switch to fitting tab (production circuit path)")
                root.currentMainTabIndex = 1
                if (!root.fittingTabLoaded)
                    fitTabDeferTimer.restart()
                fitCircuitDeferTimer.restart()
                root._integrationWaits = 0
                root._integrationStep = 2
            } else if (root._integrationStep === 2) {
                if (!fittingPageLoader.item) {
                    root._integrationWaits++
                    if (root._integrationWaits >= 24) {
                        console.warn("[eis.integration] AUTOTEST_FAIL fitting page timeout")
                        stop()
                        Qt.exit(1)
                    }
                    return
                }
                var intCdc = EisService.integrationTestCdc
                fittingPageLoader.item.circuitPreviewCdcText = intCdc
                if (fittingPageLoader.item.fitSettings)
                    fittingPageLoader.item.fitSettings.cdc = intCdc
                var n = root.circuitLayoutNodeCount()
                var hasCtr = root.circuitLayoutHasContainer()
                if (n > 0 && fittingPageLoader.item.circuitPanelLoaded && hasCtr) {
                    console.warn("[eis.integration] AUTOTEST_INTEGRATION_OK nodes=" + n
                                 + " container=1 cdc=" + intCdc)
                    console.warn("[eis.integration] AUTOTEST_PASS integration")
                    stop()
                    Qt.exit(0)
                    return
                }
                root._integrationWaits++
                if (root._integrationWaits % 4 === 0)
                    scheduleFitCircuitLayout()
                if (root._integrationWaits >= 40) {
                    console.warn("[eis.integration] AUTOTEST_FAIL circuit layout nodes="
                                 + n + " container=" + (hasCtr ? 1 : 0)
                                 + " cdc=" + intCdc)
                    stop()
                    Qt.exit(1)
                }
            }
        }
    }
}
