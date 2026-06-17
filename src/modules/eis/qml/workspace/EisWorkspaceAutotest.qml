import QtQuick
import Ms.EIS 1.0

Item {
    id: root
    required property var host

    // EC_EIS_AUTOTEST=1 — circuit layout (async) + fitting tab + performFit.
    property int _autotestStep: 0
    property int _autotestLoaderWaits: 0
    property int _autotestCircuitWaits: 0
    property int _autotestAfterFitWaits: 0

    function startAfterFitCheck() {
        _autotestAfterFitWaits = 0
        autotestAfterFitTimer.restart()
    }

    function autotestRequestCircuitLayout() {
        host.scheduleFitCircuitLayout()
    }

    Timer {
        id: autotestAfterFitTimer
        interval: 300
        repeat: true
        running: false
        onTriggered: {
            var nodes = host.circuitLayoutNodeCount()
            if (nodes > 0) {
                console.warn("[eis.autotest] AUTOTEST_CIRCUIT_OK afterFit nodes=" + nodes)
                console.warn("[eis.autotest] AUTOTEST_PASS fitFinished")
                autotestAfterFitTimer.stop()
                Qt.exit(0)
                return
            }
            root._autotestAfterFitWaits++
            if (root._autotestAfterFitWaits === 1 || root._autotestAfterFitWaits % 4 === 0)
                root.autotestRequestCircuitLayout()
            if (root._autotestAfterFitWaits >= 40) {
                console.warn("[eis.autotest] AUTOTEST_FAIL circuit layout after fit (nodes=0)")
                autotestAfterFitTimer.stop()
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
                host.refreshDatasetPageCaches()
                host.refreshFitPageCaches(true)
                root._autotestStep = 1
            } else if (root._autotestStep === 1) {
                console.warn("[EIS autotest] switch to fitting tab (production circuit path)")
                host.currentMainTabIndex = 1
                host.restartFitCircuitDeferTimer()
                root._autotestLoaderWaits = 0
                root._autotestCircuitWaits = 0
                root._autotestStep = 2
            } else if (root._autotestStep === 2) {
                if (!host.fittingPageLoader.item) {
                    root._autotestLoaderWaits++
                    console.warn("[EIS autotest] waiting for fittingPageLoader.item n=" + root._autotestLoaderWaits)
                    if (root._autotestLoaderWaits >= 24) {
                        console.warn("[eis.autotest] AUTOTEST_FAIL fitting page loader timeout")
                        autotestTimer.stop()
                        Qt.exit(1)
                    }
                    return
                }
                var nodesUi = host.circuitLayoutNodeCount()
                if (nodesUi > 0 && host.fittingPageLoader.item.circuitPanelLoaded) {
                    console.warn("[eis.autotest] AUTOTEST_CIRCUIT_OK beforeFit nodes=" + nodesUi)
                    root._autotestStep = 3
                    return
                }
                root._autotestCircuitWaits++
                if (root._autotestCircuitWaits % 3 === 0)
                    host.scheduleFitCircuitLayout()
                if (root._autotestCircuitWaits >= 24) {
                    console.warn("[eis.autotest] AUTOTEST_FAIL circuit UI (nodes=0)")
                    autotestTimer.stop()
                    Qt.exit(1)
                }
            } else if (root._autotestStep === 3) {
                console.warn("[EIS autotest] triggerExecuteFit")
                host.fittingPageLoader.item.triggerExecuteFit()
                root._autotestStep = 4
                autotestTimer.stop()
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
                host.refreshDatasetPageCaches()
                host.refreshFitPageCaches(true)
                root._integrationStep = 1
            } else if (root._integrationStep === 1) {
                console.warn("[EIS integration] switch to fitting tab (production circuit path)")
                host.currentMainTabIndex = 1
                host.restartFitCircuitDeferTimer()
                root._integrationWaits = 0
                root._integrationStep = 2
            } else if (root._integrationStep === 2) {
                if (!host.fittingPageLoader.item) {
                    root._integrationWaits++
                    if (root._integrationWaits >= 24) {
                        console.warn("[eis.integration] AUTOTEST_FAIL fitting page timeout")
                        integrationTestTimer.stop()
                        Qt.exit(1)
                    }
                    return
                }
                var intCdc = EisService.integrationTestCdc
                host.fittingPageLoader.item.circuitPreviewCdcText = intCdc
                if (host.fittingPageLoader.item.fitSettings)
                    host.fittingPageLoader.item.fitSettings.cdc = intCdc
                var n = host.circuitLayoutNodeCount()
                var hasCtr = host.circuitLayoutHasContainer()
                if (n > 0 && host.fittingPageLoader.item.circuitPanelLoaded && hasCtr) {
                    console.warn("[eis.integration] AUTOTEST_INTEGRATION_OK nodes=" + n
                                 + " container=1 cdc=" + intCdc)
                    console.warn("[eis.integration] AUTOTEST_PASS integration")
                    integrationTestTimer.stop()
                    Qt.exit(0)
                    return
                }
                root._integrationWaits++
                if (root._integrationWaits % 4 === 0)
                    host.scheduleFitCircuitLayout()
                if (root._integrationWaits >= 40) {
                    console.warn("[eis.integration] AUTOTEST_FAIL circuit layout nodes="
                                 + n + " container=" + (hasCtr ? 1 : 0)
                                 + " cdc=" + intCdc)
                    integrationTestTimer.stop()
                    Qt.exit(1)
                }
            }
        }
    }
}
