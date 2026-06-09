pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.EIS 1.0
import "../components" as EisComp

/**
 * DearEIS FittingTab layout:
 * - Left: settings frame, results frame, Parameters/Statistics/Settings tabs
 * - Right: fitted circuit + Nyquist/Bode/impedance/residuals plots
 */
Item {
    id: root

    property var theme: null
    property var dataRows: []
    property var fitRows: []
    property var dataSetSummaries: []
    property var fitSummaries: []
    property string activeDataSetUuid: ""
    property string activeFitUuid: ""
    property var activeFitResult: ({})
    property var parameterRowsCache: []
    property int fitOutputRevision: 0
    property var defaultSettings: ({})
    property string fitStatistics: ""
    property bool busy: false

    signal performFitRequested(var settings)
    signal refreshFitResultsRequested()
    signal prepareHeavyPlotsRequested()
    signal dataSetSelected(string uuid)
    signal fitResultSelected(string uuid)
    signal deleteFitRequested(string fitUuid)
    signal applyFitSettingsRequested(var settings)
    signal copyOutputRequested(int outputIndex)

    readonly property int sidebarWidth: 350
    readonly property int formLabelWidth: 56
    readonly property int formControlHeight: 30
    /** 5 grid rows + action row + margins/spacing */
    readonly property int fitSettingsPanelHeight: 268
    readonly property int cdcEditButtonWidth: 50
    readonly property int circuitPreviewHeight: 220
    readonly property var outputLabels: [
        qsTr("CDC - 基础"),
        qsTr("CDC - 扩展"),
        qsTr("SymPy - 表达式"),
        qsTr("LaTeX - 公式")
    ]
    readonly property var methodLabels: [
        qsTr("自动"), qsTr("Levenberg-Marquardt"), qsTr("最小二乘"), qsTr("BFGS")
    ]
    readonly property var weightLabels: [
        qsTr("自动"), qsTr("比例"), qsTr("模值"), qsTr("均匀")
    ]
    readonly property var methodValues: ["auto", "leastsq", "least_squares", "bfgs"]
    readonly property var weightValues: ["auto", "proportional", "modulus", "unity"]

    property var fitSettings: ({
        cdc: "R(RQ)(RQ)",
        method: "auto",
        weight: "auto",
        max_nfev: 1000,
        timeout: 0
    })

    property var dataSetComboModel: []
    property var fitComboModel: []
    property int dataSetComboIndex: 0
    property int fitComboIndex: 0
    property int outputComboIndex: 0
    property bool _refreshingCombos: false
    /** Right panel: DearEIS — circuit always on top; plots via staged Loader below. */
    property bool heavyResultsEnabled: false
    property bool heavyPlotLoaderActive: false
    property bool plotDataReady: false
    property var plotOverlayRows: []
    property bool showResidualsTab: false
    property var _pendingPerformFitSettings: null
    /** Blocks fitting UI without EisService.busy (busyChanged crashes primary-host during performFit). */
    property bool localFitBusy: false
    readonly property bool uiBlocked: root.localFitBusy || root.busy

    onUiBlockedChanged: {
        if (root.uiBlocked) {
            root._frozenParameterRows = root.parameterRows
            root._frozenStatisticsRows = root.statisticsRows
            root._frozenSettingsRows = root.settingsRows
        } else {
            root._frozenParameterRows = null
            root._frozenStatisticsRows = null
            root._frozenSettingsRows = null
        }
    }
    /** Stable array for EisPlotPanel — never bind rows: cappedRowsForPlot() inline (binding loop). */
    property var plotDataRowsCached: []
    readonly property int maxPlotPoints: 400
    property int methodComboIndexCached: 0
    property int weightComboIndexCached: 0
    property string circuitPreviewCdcText: "R(RQ)(RQ)"
    /** Defer circuit Canvas until EisWorkspacePage has async layout (primary-host stack). */
    property bool circuitPanelLoaded: false
    property var parameterRows: []
    property var statisticsRows: []
    property var settingsRows: []
    /** While fitting, freeze table bindings to avoid 3× Repeater refresh storms. */
    property var _frozenParameterRows: null
    property var _frozenStatisticsRows: null
    property var _frozenSettingsRows: null

    readonly property bool hasFitResult: activeFitUuid.length > 0

    function cappedRowsForPlot(src) {
        var list = src || []
        var maxPts = root.maxPlotPoints
        if (list.length <= maxPts)
            return list
        var out = []
        var step = list.length / maxPts
        for (var i = 0; i < list.length && out.length < maxPts; i += Math.max(1, Math.floor(step)))
            out.push(list[i])
        return out
    }

    function refreshPlotRowCaches() {
        root.plotDataRowsCached = root.cappedRowsForPlot(root.dataRows)
    }

    function heavyLog(msg) {
        console.warn("[EIS heavy]", msg)
    }

    function beginShowHeavyPlots() {
        heavyLog("1 begin — dataRows=" + (root.dataRows ? root.dataRows.length : 0)
                 + " fitRows=" + (root.fitRows ? root.fitRows.length : 0)
                 + " cdc=" + root.circuitPreviewCdcText)
        heavyEnableDeferTimer.stop()
        heavyPlotLoaderTimer.stop()
        heavyOverlayTimer.stop()
        heavyResidualsTimer.stop()
        heavyLog("2 clearing heavy state")
        root.heavyResultsEnabled = false
        root.heavyPlotLoaderActive = false
        root.plotOverlayRows = []
        root.plotDataReady = false
        root.showResidualsTab = false
        heavyLog("3 prepareHeavyPlotsRequested (overlay cache async in workspace)")
        root.prepareHeavyPlotsRequested()
        root.refreshPlotRowCaches()
        heavyLog("4 schedule heavyEnableDeferTimer 200ms")
        heavyEnableDeferTimer.restart()
        heavyLog("5 begin done")
    }

    /** Keep plot Loader mounted; suspendPaint during fit avoids Canvas teardown stack overflow. */
    function refreshHeavyPlotsInPlace() {
        heavyLog("refreshInPlace — loader stays active overlay="
                 + (root.fitRows ? root.fitRows.length : 0))
        heavyEnableDeferTimer.stop()
        heavyPlotLoaderTimer.stop()
        heavyOverlayTimer.stop()
        heavyResidualsTimer.stop()
        if (!root.heavyPlotLoaderActive) {
            root.beginShowHeavyPlots()
            return
        }
        root.heavyResultsEnabled = true
        root.plotDataReady = true
        root.refreshPlotRowCaches()
        root.prepareHeavyPlotsRequested()
        if (root.fitRows && root.fitRows.length > 0)
            root.plotOverlayRows = root.cappedRowsForPlot(root.fitRows)
        heavyOverlayTimer.restart()
        heavyResidualsTimer.restart()
    }

    function showHeavyPlotsAfterFit() {
        if (root.heavyPlotLoaderActive)
            root.refreshHeavyPlotsInPlace()
        else
            root.beginShowHeavyPlots()
    }

    function defaultFitSettings() {
        return {
            cdc: defaultSettings.cdc || "R(RQ)(RQ)",
            method: defaultSettings.method || "auto",
            weight: defaultSettings.weight || "auto",
            max_nfev: defaultSettings.max_nfev || 1000,
            timeout: defaultSettings.timeout || 0
        }
    }

    /** DearEIS SettingsMenu.parse_cdc — validate and sync CDC field. */
    function parseCdcField() {
        var text = cdcField.text.trim()
        if (text.length === 0)
            return false
        if (!EisService.validateCdc(text))
            return false
        root.fitSettings.cdc = text
        cdcField.text = text
        if (root.activeFitUuid.length === 0) {
            root.circuitPreviewCdcText = text
            EisService.scheduleCircuitPreviewLayout(text)
        }
        return true
    }

    /** DearEIS FittingTab.show_circuit_editor */
    function showCircuitEditor() {
        if (!EisService.cppCircuitEditorEnabled)
            return
        var cdc = root.fitSettings.cdc || cdcField.text || ""
        EisService.prepareCircuitEditor(cdc, root.cappedRowsForPlot(root.dataRows), 10)
        circuitEditorDialog.initialCdc = cdc
        circuitEditorDialog.hasExperimentalData = root.dataRows.length > 0
        circuitEditorDialog.previewDataRows = root.cappedRowsForPlot(root.dataRows)
        root._cdcBeforeCircuitEditor = root.circuitPreviewCdcText
        circuitEditorDialog.open()
    }

    /** DearEIS FittingTab.accept_circuit */
    function acceptCircuit(cdc) {
        var text = (cdc || "").trim()
        if (text.length === 0)
            return
        if (!EisService.validateCdc(text) && !EisService.circuitEditor.circuitValid)
            return
        root.fitSettings.cdc = text
        cdcField.text = text
        root.circuitPreviewCdcText = text
        EisService.scheduleCircuitPreviewLayout(text)
    }

    function restoreCircuitPreviewAfterEditor() {
        var restore = root._cdcBeforeCircuitEditor || root.fitSettings.cdc || ""
        if (restore.length > 0)
            EisService.scheduleCircuitPreviewLayout(restore)
    }

    property string _cdcBeforeCircuitEditor: ""

    function formatNum(n, digits) {
        if (n === undefined || n === null || isNaN(Number(n)))
            return "-"
        var x = Number(n)
        if (Math.abs(x) >= 1000 || (Math.abs(x) > 0 && Math.abs(x) < 0.01))
            return x.toExponential(2)
        return x.toFixed(digits !== undefined ? digits : 4)
    }

    function parameterTableRows() {
        var rows = []
        var params = activeFitResult.parameters
        if (!params || typeof params !== "object")
            return rows
        var elemKeys = Object.keys(params)
        for (var e = 0; e < elemKeys.length; ++e) {
            var elem = elemKeys[e]
            var elemMap = params[elem]
            if (!elemMap)
                continue
            var symKeys = Object.keys(elemMap)
            for (var s = 0; s < symKeys.length; ++s) {
                var sym = symKeys[s]
                var p = elemMap[sym]
                if (!p)
                    continue
                var err = "-"
                if (p.stderr !== undefined && !isNaN(Number(p.stderr)) && Number(p.value) !== 0)
                    err = formatNum(Math.abs(Number(p.stderr) / Number(p.value)) * 100, 2)
                rows.push({
                    element: elem,
                    parameter: sym,
                    value: formatNum(p.value, 4),
                    error: err
                })
            }
        }
        return rows
    }

    function statisticsTableRows() {
        if (activeFitUuid.length === 0)
            return []
        var fit = activeFitResult
        if (!fit)
            return []
        return [
            { label: qsTr("log χ² (pseudo)"), value: formatNum(Math.log10(Math.max(fit.pseudo_chisqr || 1e-12, 1e-12)), 3) },
            { label: qsTr("log χ²"), value: formatNum(Math.log10(Math.max(fit.chisqr || 1e-12, 1e-12)), 3) },
            { label: qsTr("log χ² (reduced)"), value: formatNum(Math.log10(Math.max(fit.red_chisqr || 1e-12, 1e-12)), 3) },
            { label: qsTr("Akaike inf. crit."), value: formatNum(fit.aic, 3) },
            { label: qsTr("Bayesian inf. crit."), value: formatNum(fit.bic, 3) },
            { label: qsTr("自由度"), value: fit.nfree !== undefined ? String(fit.nfree) : "-" },
            { label: qsTr("数据点数"), value: fit.ndata !== undefined ? String(fit.ndata) : "-" },
            { label: qsTr("函数评估次数"), value: fit.nfev !== undefined ? String(fit.nfev) : "-" },
            { label: qsTr("方法"), value: methodLabelFor(fit.method || fitSettings.method) },
            { label: qsTr("权重"), value: weightLabelFor(fit.weight || fitSettings.weight) }
        ]
    }

    function methodLabelFor(value) {
        var i = methodValues.indexOf(String(value || "auto"))
        return i >= 0 ? methodLabels[i] : String(value || "-")
    }

    function weightLabelFor(value) {
        var i = weightValues.indexOf(String(value || "auto"))
        return i >= 0 ? weightLabels[i] : String(value || "-")
    }

    function settingsTableRows() {
        var fit = activeFitResult
        var s = fit && fit.settings && Object.keys(fit.settings).length > 0 ? fit.settings : fitSettings
        return [
            { label: qsTr("电路"), value: s.cdc || fitSettings.cdc || "-" },
            { label: qsTr("方法"), value: s.method ? methodLabelFor(s.method) : methodLabelFor(fitSettings.method) },
            { label: qsTr("权重"), value: s.weight ? weightLabelFor(s.weight) : weightLabelFor(fitSettings.weight) },
            { label: qsTr("最大函数求值次数"), value: s.max_nfev !== undefined ? String(s.max_nfev) : String(fitSettings.max_nfev || 0) },
            { label: qsTr("超时"), value: s.timeout !== undefined ? String(s.timeout) : String(fitSettings.timeout || 0) }
        ]
    }

    function refreshResultTables() {
        parameterRows = parameterRowsCache.length > 0 ? parameterRowsCache : parameterTableRows()
        statisticsRows = statisticsTableRows()
        settingsRows = settingsTableRows()
    }

    /** DearEIS select_fit_result: circuit_preview.update(parse_cdc(fit.settings.cdc)). */
    function updateCircuitPreviewCdcText() {
        if (root.activeFitUuid.length > 0 && root.activeFitResult && root.activeFitResult.cdc
                && String(root.activeFitResult.cdc).length > 0) {
            circuitPreviewCdcText = String(root.activeFitResult.cdc)
            return
        }
        var fitCdc = ""
        if (EisService.circuitPreviewCdc && EisService.circuitPreviewCdc.length > 0
                && root.activeFitUuid.length > 0)
            fitCdc = EisService.circuitPreviewCdc
        circuitPreviewCdcText = fitCdc.length > 0 ? fitCdc : (fitSettings.cdc || "")
    }

    function syncFitComboIndexOnly() {
        _refreshingCombos = true
        var summaries = dataSetSummaries || []
        var fits = fitSummaries || []
        for (var di = 0; di < summaries.length; ++di) {
            if (summaries[di].uuid === activeDataSetUuid) {
                dataSetComboIndex = di
                break
            }
        }
        for (var fi = 0; fi < fits.length; ++fi) {
            if (fits[fi].uuid === activeFitUuid) {
                fitComboIndex = fi
                break
            }
        }
        _refreshingCombos = false
    }

    property int _fitUiStep: 0

    function rebuildFitComboLabelsOnly() {
        var summaries = dataSetSummaries || []
        var fits = fitSummaries || []
        var dsLabels = []
        for (var i = 0; i < summaries.length; ++i) {
            var d = summaries[i]
            dsLabels.push((d && (d.label || d.name)) ? (d.label || d.name) : "")
        }
        var fitLabels = []
        for (var j = 0; j < fits.length; ++j) {
            var f = fits[j]
            var cdc = f && f.cdc ? String(f.cdc) : ""
            var ts = f && f.timestamp ? String(f.timestamp) : ""
            if (cdc.length > 0)
                fitLabels.push(ts.length > 0 ? cdc + " (" + ts + ")" : cdc)
            else
                fitLabels.push(qsTr("拟合结果"))
        }
        dataSetComboModel = dsLabels
        fitComboModel = fitLabels
        syncFitComboIndexOnly()
    }

    function applyFitOutputFromRevision() {
        root._fitUiStep = 0
        fitUiApplyTimer.restart()
    }

    Timer {
        id: fitUiApplyTimer
        interval: 180
        repeat: true
        onTriggered: {
            if (root._fitUiStep === 0) {
                root.updateCircuitPreviewCdcText()
                root.rebuildFitComboLabelsOnly()
                root._fitUiStep = 1
            } else if (root._fitUiStep === 1) {
                parameterRows = parameterRowsCache.length > 0 ? parameterRowsCache : []
                root._fitUiStep = 2
            } else if (root._fitUiStep === 2) {
                statisticsRows = statisticsTableRows()
                root._fitUiStep = 3
            } else {
                settingsRows = settingsTableRows()
                root._fitUiStep = 0
                stop()
            }
        }
    }

    Timer {
        id: heavyEnableDeferTimer
        interval: 200
        repeat: false
        onTriggered: {
            root.heavyLog("6 heavyEnableDeferTimer — heavyResultsEnabled=true (plots)")
            root.heavyResultsEnabled = true
            heavyPlotLoaderTimer.restart()
        }
    }

    Timer {
        id: heavyPlotLoaderTimer
        interval: 450
        repeat: false
        onTriggered: {
            if (!root.heavyResultsEnabled || !root.hasFitResult) {
                root.heavyLog("7 heavyPlotLoaderTimer skipped enabled=" + root.heavyResultsEnabled)
                return
            }
            root.heavyLog("8 heavyPlotLoaderTimer — plotDataReady + heavyPlotLoaderActive")
            root.plotDataReady = true
            root.heavyPlotLoaderActive = true
        }
    }

    Timer {
        id: heavyOverlayTimer
        interval: 600
        repeat: false
        onTriggered: {
            if (!root.heavyResultsEnabled || !root.heavyPlotLoaderActive) {
                root.heavyLog("9 heavyOverlayTimer skipped")
                return
            }
            var n = root.fitRows ? root.fitRows.length : 0
            root.heavyLog("10 heavyOverlayTimer — assign plotOverlayRows from fitRows n=" + n)
            root.plotOverlayRows = root.cappedRowsForPlot(root.fitRows)
            root.heavyLog("11 heavyOverlayTimer done overlay n=" + root.plotOverlayRows.length)
        }
    }

    Timer {
        id: heavyResidualsTimer
        interval: 900
        repeat: false
        onTriggered: {
            if (root.heavyResultsEnabled && root.heavyPlotLoaderActive) {
                root.heavyLog("12 heavyResidualsTimer — showResidualsTab=true")
                root.showResidualsTab = true
            }
        }
    }

    function refreshComboModels() {
        _refreshingCombos = true
        var summaries = dataSetSummaries || []
        var fits = fitSummaries || []
        var dsLabels = []
        for (var i = 0; i < summaries.length; ++i) {
            var d = summaries[i]
            dsLabels.push((d && (d.label || d.name)) ? (d.label || d.name) : "")
        }
        dataSetComboModel = dsLabels

        var fitLabels = []
        for (var j = 0; j < fits.length; ++j) {
            var f = fits[j]
            var cdc = f && f.cdc ? String(f.cdc) : ""
            var ts = f && f.timestamp ? String(f.timestamp) : ""
            if (cdc.length > 0)
                fitLabels.push(ts.length > 0 ? cdc + " (" + ts + ")" : cdc)
            else
                fitLabels.push(qsTr("拟合结果"))
        }
        fitComboModel = fitLabels

        for (var di = 0; di < summaries.length; ++di) {
            if (summaries[di].uuid === activeDataSetUuid) {
                dataSetComboIndex = di
                break
            }
        }
        for (var fi = 0; fi < fits.length; ++fi) {
            if (fits[fi].uuid === activeFitUuid) {
                fitComboIndex = fi
                break
            }
        }
        _refreshingCombos = false
    }

    function syncMethodWeightIndices() {
        var mi = methodValues.indexOf(String(fitSettings.method || "auto"))
        var wi = weightValues.indexOf(String(fitSettings.weight || "auto"))
        methodComboIndexCached = mi >= 0 ? mi : 0
        weightComboIndexCached = wi >= 0 ? wi : 0
    }

    function parseNonNegativeInt(text, fallback, maxValue) {
        var n = Number(String(text || "").replace(/,/g, "").trim())
        if (isNaN(n) || n < 0)
            n = fallback
        n = Math.floor(n)
        if (maxValue !== undefined)
            n = Math.min(maxValue, n)
        return Math.max(0, n)
    }

    function syncNumericFitFields() {
        maxNfevField.text = String(parseNonNegativeInt(fitSettings.max_nfev, 1000, 1000000))
        timeoutField.text = String(parseNonNegativeInt(fitSettings.timeout, 0, 86400))
    }

    function commitNumericFitFields() {
        var maxNfev = parseNonNegativeInt(maxNfevField.text, fitSettings.max_nfev || 1000, 1000000)
        var timeout = parseNonNegativeInt(timeoutField.text, fitSettings.timeout || 0, 86400)
        fitSettings.max_nfev = maxNfev
        fitSettings.timeout = timeout
        maxNfevField.text = String(maxNfev)
        timeoutField.text = String(timeout)
    }

    function syncFitSettingsFromActiveResult() {
        if (!activeFitResult || !activeFitResult.settings)
            return
        var s = activeFitResult.settings
        fitSettings = {
            cdc: s.cdc || fitSettings.cdc,
            method: s.method || fitSettings.method,
            weight: s.weight || fitSettings.weight,
            max_nfev: s.max_nfev !== undefined ? s.max_nfev : fitSettings.max_nfev,
            timeout: s.timeout !== undefined ? s.timeout : fitSettings.timeout
        }
        cdcField.text = fitSettings.cdc
        syncNumericFitFields()
        syncMethodWeightIndices()
        updateCircuitPreviewCdcText()
    }

    Component.onCompleted: Qt.callLater(function() {
        fitSettings = defaultFitSettings()
        cdcField.text = fitSettings.cdc
        syncNumericFitFields()
        syncMethodWeightIndices()
        refreshComboModels()
        root.refreshPlotRowCaches()
        root.updateCircuitPreviewCdcText()
        if (root.hasFitResult) {
            fitRevisionUiTimer.restart()
            if (!root.uiBlocked)
                Qt.callLater(root.showHeavyPlotsAfterFit)
        }
    })

    onFitOutputRevisionChanged: {
        if (root.fitOutputRevision > 0) {
            fitRevisionUiTimer.restart()
            if (root.hasFitResult && !root.uiBlocked)
                Qt.callLater(root.showHeavyPlotsAfterFit)
        }
    }

    function stopHeavyPanelTimers() {
        heavyEnableDeferTimer.stop()
        heavyPlotLoaderTimer.stop()
        heavyOverlayTimer.stop()
        heavyResidualsTimer.stop()
        heavyTeardownUnloadTimer.stop()
    }

    /** Suspend Canvas paint (uiBlocked) instead of unloading Loader — same path for EC_EIS_AUTOTEST. */
    function triggerExecuteFit() {
        root.commitNumericFitFields()
        root.heavyLog("execute fit (keep plots, suspend paint)")
        root.localFitBusy = true
        root._pendingPerformFitSettings = {
            cdc: root.fitSettings.cdc,
            method: root.fitSettings.method,
            weight: root.fitSettings.weight,
            max_nfev: root.fitSettings.max_nfev,
            timeout: root.fitSettings.timeout
        }
        performFitDeferTimer.stop()
        root.stopHeavyPanelTimers()
        performFitDeferTimer.restart()
    }

    function teardownHeavyPanel() {
        root.stopHeavyPanelTimers()
        root.plotDataReady = false
        root.plotOverlayRows = []
        root.showResidualsTab = false
        root.heavyPlotLoaderActive = false
        if (root.heavyResultsEnabled)
            heavyTeardownUnloadTimer.restart()
        else
            root.heavyResultsEnabled = false
    }

    Timer {
        id: heavyTeardownUnloadTimer
        interval: 80
        repeat: false
        onTriggered: {
            root.heavyLog("heavyTeardownUnloadTimer — heavyResultsEnabled=false")
            root.heavyResultsEnabled = false
        }
    }

    /** Brief defer so suspendPaint takes effect before C++ fit (no Loader teardown needed). */
    Timer {
        id: performFitDeferTimer
        interval: 150
        repeat: false
        onTriggered: {
            if (!root._pendingPerformFitSettings)
                return
            var settings = root._pendingPerformFitSettings
            root._pendingPerformFitSettings = null
            root.performFitRequested(settings)
        }
    }

    onBusyChanged: {
        if (root.busy)
            root.stopHeavyPanelTimers()
    }

    Connections {
        target: EisService
        function onFitFinished() {
            root.localFitBusy = false
            Qt.callLater(root.updateCircuitPreviewCdcText)
        }
        function onCircuitPreviewLayoutChanged() {
            Qt.callLater(root.updateCircuitPreviewCdcText)
        }
        function onErrorOccurred() {
            if (root.localFitBusy)
                root.localFitBusy = false
        }
    }

    onActiveFitUuidChanged: {
        Qt.callLater(root.updateCircuitPreviewCdcText)
        if (root.activeFitUuid.length > 0 && !root.uiBlocked)
            Qt.callLater(root.showHeavyPlotsAfterFit)
    }
    onActiveFitResultChanged: Qt.callLater(root.updateCircuitPreviewCdcText)

    onDataRowsChanged: root.refreshPlotRowCaches()

    onFitRowsChanged: {
        if (root.heavyPlotLoaderActive && root.heavyResultsEnabled && !root.uiBlocked
                && root.fitRows && root.fitRows.length > 0)
            root.plotOverlayRows = root.cappedRowsForPlot(root.fitRows)
    }

    onHeavyResultsEnabledChanged: {
        root.heavyLog("heavyResultsEnabled -> " + root.heavyResultsEnabled)
        if (root.heavyResultsEnabled) {
            heavyPlotLoaderTimer.restart()
            heavyOverlayTimer.stop()
            heavyResidualsTimer.stop()
        } else {
            root.stopHeavyPanelTimers()
            root.heavyPlotLoaderActive = false
            root.plotDataReady = false
            root.plotOverlayRows = []
            root.showResidualsTab = false
        }
    }

    Timer {
        id: fitRevisionUiTimer
        interval: 200
        repeat: false
        onTriggered: root.applyFitOutputFromRevision()
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.inesaHomeContentBg

        RowLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 16

            // --- Left sidebar ---
            Rectangle {
                Layout.preferredWidth: root.sidebarWidth
                Layout.minimumWidth: 300
                Layout.fillHeight: true
                radius: Theme.radiusMedium
                color: "#FFFFFF"
                border.color: "#DCE3EB"
                border.width: 1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 12

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: root.fitSettingsPanelHeight - 20
                        Layout.minimumHeight: root.fitSettingsPanelHeight - 16
                        radius: Theme.radiusSmall
                        color: "#F8FAFD"
                        border.color: "#D5DEE8"
                        border.width: 1

                        ColumnLayout {
                            id: fitSettingsCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 12
                            spacing: 8

                            GridLayout {
                                columns: 2
                                columnSpacing: 10
                                rowSpacing: 10
                                Layout.fillWidth: true

                                Label { text: qsTr("电路"); color: Theme.textSecondary; font.pixelSize: 12 }
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8
                                    TextField {
                                        id: cdcField
                                        Layout.fillWidth: true
                                        implicitHeight: root.formControlHeight
                                        color: Theme.textPrimary
                                        placeholderText: qsTr("例如 R(RQ)(RQ)")
                                        placeholderTextColor: Theme.textDisabled
                                        background: Rectangle {
                                            radius: 4
                                            color: "#FFFFFF"
                                            border.color: "#D1D9E5"
                                        }
                                        onTextChanged: {
                                            if (text !== root.fitSettings.cdc)
                                                root.fitSettings.cdc = text
                                            if (root.activeFitUuid.length === 0) {
                                                root.circuitPreviewCdcText = text
                                                if (text.length > 0)
                                                    EisService.scheduleCircuitPreviewLayout(text)
                                            }
                                        }
                                        Keys.onReturnPressed: root.parseCdcField()
                                        Keys.onEnterPressed: root.parseCdcField()
                                    }
                                    Button {
    
                                        text: qsTr("编辑")
                                        implicitHeight: root.formControlHeight
                                        leftPadding: 6
                                        rightPadding: 6
                                        Layout.preferredWidth: root.cdcEditButtonWidth
                                        visible: EisService.cppCircuitEditorEnabled
                                        enabled: EisService.cppCircuitEditorEnabled
                                        ToolTip.visible: hovered
                                        ToolTip.text: qsTr("打开电路编辑器")
                                        onClicked: root.showCircuitEditor()
                                    }
                                }

                                Label { text: qsTr("方法"); color: Theme.textSecondary; font.pixelSize: 12 }
                                ComboBox {
                                    Layout.fillWidth: true
                                    implicitHeight: root.formControlHeight
                                    topPadding: 0
                                    bottomPadding: 0
                                    model: root.methodLabels
                                    currentIndex: root.methodComboIndexCached
                                    onActivated: {
                                        root.methodComboIndexCached = currentIndex
                                        root.fitSettings.method = root.methodValues[currentIndex]
                                    }
                                }

                                Label { text: qsTr("权重"); color: Theme.textSecondary; font.pixelSize: 12 }
                                ComboBox {
                                    Layout.fillWidth: true
                                    implicitHeight: root.formControlHeight
                                    topPadding: 0
                                    bottomPadding: 0
                                    model: root.weightLabels
                                    currentIndex: root.weightComboIndexCached
                                    onActivated: {
                                        root.weightComboIndexCached = currentIndex
                                        root.fitSettings.weight = root.weightValues[currentIndex]
                                    }
                                }

                                Label { text: qsTr("最大函数求值次数"); color: Theme.textSecondary; font.pixelSize: 12 }
                                TextField {
                                    id: maxNfevField
                                    Layout.fillWidth: true
                                    implicitHeight: root.formControlHeight
                                    color: Theme.textPrimary
                                    placeholderTextColor: Theme.textDisabled
                                    inputMethodHints: Qt.ImhDigitsOnly
                                    background: Rectangle {
                                        radius: 4
                                        color: "#FFFFFF"
                                        border.color: "#D1D9E5"
                                    }
                                    onEditingFinished: root.commitNumericFitFields()
                                }

                                Label { text: qsTr("超时"); color: Theme.textSecondary; font.pixelSize: 12 }
                                TextField {
                                    id: timeoutField
                                    Layout.fillWidth: true
                                    implicitHeight: root.formControlHeight
                                    color: Theme.textPrimary
                                    placeholderTextColor: Theme.textDisabled
                                    inputMethodHints: Qt.ImhDigitsOnly
                                    background: Rectangle {
                                        radius: 4
                                        color: "#FFFFFF"
                                        border.color: "#D1D9E5"
                                    }
                                    onEditingFinished: root.commitNumericFitFields()
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.preferredHeight: root.formControlHeight + 4
                                spacing: 8
                                Button {
                                    Layout.preferredWidth: 28
                                    Layout.preferredHeight: root.formControlHeight
                                    text: "?"
                                    flat: true
                                    ToolTip.visible: hovered
                                    ToolTip.text: qsTr("使用当前电路与算法设置对所选数据集执行拟合。")
                                }
                                Button {
                                    Layout.fillWidth: true
                                    text: qsTr("执行")
                                    implicitHeight: root.formControlHeight
                                    enabled: !root.uiBlocked && root.dataRows.length > 0
                                    onClicked: root.triggerExecuteFit()
                                }
                                Button {
                                    Layout.preferredWidth: 72
                                    text: qsTr("重置")
                                    implicitHeight: root.formControlHeight
                                    onClicked: {
                                        root.fitSettings = root.defaultFitSettings()
                                        cdcField.text = root.fitSettings.cdc
                                        root.syncNumericFitFields()
                                        root.syncMethodWeightIndices()
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 130
                        Layout.minimumHeight: 118
                        radius: Theme.radiusSmall
                        color: "#F8FAFD"
                        border.color: "#D5DEE8"
                        border.width: 1

                        ColumnLayout {
                            id: fitResultsCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 12
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.preferredHeight: root.formControlHeight
                                spacing: 8
                                Label { Layout.preferredWidth: root.formLabelWidth; text: qsTr("数据集"); color: Theme.textSecondary; font.pixelSize: 12 }
                                ComboBox {
                                    Layout.fillWidth: true
                                    implicitHeight: root.formControlHeight
                                    topPadding: 0
                                    bottomPadding: 0
                                    model: root.dataSetComboModel
                                    currentIndex: root.dataSetComboIndex
                                    onActivated: {
                                        if (root._refreshingCombos) return
                                        root.dataSetComboIndex = currentIndex
                                        if (currentIndex >= 0 && currentIndex < root.dataSetSummaries.length)
                                            root.dataSetSelected(root.dataSetSummaries[currentIndex].uuid)
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.preferredHeight: root.formControlHeight
                                spacing: 8
                                Label { Layout.preferredWidth: root.formLabelWidth; text: qsTr("结果"); color: Theme.textSecondary; font.pixelSize: 12 }
                                ComboBox {
                                    Layout.fillWidth: true
                                    implicitHeight: root.formControlHeight
                                    topPadding: 0
                                    bottomPadding: 0
                                    model: root.fitComboModel
                                    enabled: root.fitSummaries.length > 0
                                    currentIndex: root.fitComboIndex
                                    onActivated: {
                                        if (root._refreshingCombos) return
                                        root.fitComboIndex = currentIndex
                                        if (currentIndex >= 0 && currentIndex < root.fitSummaries.length) {
                                            root.fitResultSelected(root.fitSummaries[currentIndex].uuid)
                                            root.syncFitSettingsFromActiveResult()
                                        }
                                    }
                                }
                                Button {
                                    Layout.preferredWidth: root.cdcEditButtonWidth
                                    text: qsTr("删除")
                                    implicitHeight: root.formControlHeight
                                    enabled: root.activeFitUuid.length > 0
                                    onClicked: root.deleteFitRequested(root.activeFitUuid)
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.preferredHeight: root.formControlHeight
                                spacing: 8
                                Label { Layout.preferredWidth: root.formLabelWidth; text: qsTr("输出"); color: Theme.textSecondary; font.pixelSize: 12 }
                                ComboBox {
                                    Layout.fillWidth: true
                                    implicitHeight: root.formControlHeight
                                    topPadding: 0
                                    bottomPadding: 0
                                    model: root.outputLabels
                                    currentIndex: root.outputComboIndex
                                    onActivated: root.outputComboIndex = currentIndex
                                }
                                Button {
                                    Layout.preferredWidth: root.cdcEditButtonWidth
                                    text: qsTr("复制")
                                    implicitHeight: root.formControlHeight
                                    enabled: root.activeFitUuid.length > 0
                                    onClicked: root.copyOutputRequested(root.outputComboIndex)
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Theme.radiusSmall
                        color: "#FFFFFF"
                        border.color: "#D5DEE8"
                        border.width: 1

                        EisFitResultsPanel {
                            anchors.fill: parent
                            anchors.margins: 4
                            // Do NOT toggle visible — 3× Repeater teardown on uiBlocked re-entered QML
                            // and overflowed primary-host stack (dataset tab has no such panel).
                            enabled: !root.uiBlocked
                            opacity: root.uiBlocked ? 0.72 : 1
                            parameterRows: root.uiBlocked && root._frozenParameterRows
                                ? root._frozenParameterRows : root.parameterRows
                            statisticsRows: root.uiBlocked && root._frozenStatisticsRows
                                ? root._frozenStatisticsRows : root.statisticsRows
                            settingsRows: root.uiBlocked && root._frozenSettingsRows
                                ? root._frozenSettingsRows : root.settingsRows
                            hasFitResult: root.hasFitResult
                            onApplyFittedAsInitialRequested: root.applyFitSettingsRequested(root.fitSettings)
                            onApplySettingsRequested: {
                                root.syncFitSettingsFromActiveResult()
                                root.applyFitSettingsRequested(root.fitSettings)
                            }
                        }

                        Rectangle {
                            anchors.top: parent.top
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.topMargin: 8
                            visible: root.uiBlocked
                            z: 1
                            radius: 4
                            color: "#E8EEF5"
                            border.color: "#C5D0DC"
                            border.width: 1
                            implicitWidth: fitBusyBadgeLabel.implicitWidth + 16
                            implicitHeight: fitBusyBadgeLabel.implicitHeight + 8
                            Label {
                                id: fitBusyBadgeLabel
                                anchors.centerIn: parent
                                text: qsTr("正在拟合…")
                                color: Theme.textSecondary
                                font.pixelSize: 12
                            }
                        }
                    }
                }
            }

            // --- Right: DearEIS FittingTab — fitted circuit (top) + plot tabs (below) ---
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Label {
                        text: qsTr("已拟合电路")
                        color: Theme.textPrimary
                        font.pixelSize: 13
                        font.weight: Font.Medium
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: root.circuitPreviewHeight
                        radius: Theme.radiusMedium
                        color: "#FFFFFF"
                        border.color: "#DCE3EB"
                        border.width: 1

                        Loader {
                            id: circuitPreviewLoader
                            anchors.fill: parent
                            anchors.margins: 8
                            active: root.circuitPanelLoaded
                            sourceComponent: circuitPreviewComponent
                        }

                        Component {
                            id: circuitPreviewComponent
                            EisComp.EisCircuitPreview {
                                cdc: root.circuitPreviewCdcText
                                suspendPaint: root.uiBlocked
                            }
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Loader {
                        id: heavyPlotLoader
                        anchors.fill: parent
                        active: root.heavyPlotLoaderActive
                        sourceComponent: fitPlotOnlyComponent
                        onStatusChanged: {
                            if (status === Loader.Ready)
                                root.heavyLog("plotLoader status=Ready")
                            else if (status === Loader.Loading)
                                root.heavyLog("plotLoader status=Loading")
                            else if (status === Loader.Error)
                                root.heavyLog("plotLoader status=Error")
                        }
                        onLoaded: {
                            root.heavyLog("plotLoader onLoaded — schedule overlay/residual timers")
                            heavyOverlayTimer.restart()
                            heavyResidualsTimer.restart()
                        }
                    }

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: Math.min(parent.width - 32, 360)
                        spacing: 12
                        visible: !root.heavyResultsEnabled && !root.heavyPlotLoaderActive

                        Label {
                            Layout.fillWidth: true
                            text: root.hasFitResult
                                ? qsTr("正在加载图表…")
                                : qsTr("执行拟合后显示 Nyquist/Bode 图")
                            color: Theme.textDisabled
                            font.pixelSize: 13
                            wrapMode: Text.WordWrap
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }

                    Rectangle {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 12
                        visible: root.uiBlocked && root.heavyPlotLoaderActive
                        z: 2
                        radius: 4
                        color: "#E8EEF5"
                        opacity: 0.92
                        border.color: "#C5D0DC"
                        border.width: 1
                        implicitWidth: plotBusyBadgeLabel.implicitWidth + 16
                        implicitHeight: plotBusyBadgeLabel.implicitHeight + 8
                        Label {
                            id: plotBusyBadgeLabel
                            anchors.centerIn: parent
                            text: qsTr("正在拟合…")
                            color: Theme.textSecondary
                            font.pixelSize: 12
                        }
                    }
                }
            }
        }
    }

    TextMetrics {
        id: editCdcTextMetrics
        text: qsTr("编辑")
        font.pixelSize: Theme.fontSizeSmall
    }

    EisComp.EisCircuitEditorDialog {
        id: circuitEditorDialog
        parent: root
        darkTheme: false
        onAccepted: function(cdc) { root.acceptCircuit(cdc) }
        onRejected: root.restoreCircuitPreviewAfterEditor()
    }

    Component {
        id: fitPlotOnlyComponent
        Rectangle {
            radius: Theme.radiusMedium
            color: "#FFFFFF"
            border.color: "#DCE3EB"
            border.width: 1
            implicitWidth: parent ? parent.width : 320
            implicitHeight: parent ? parent.height : 240

            EisComp.EisPlotPanel {
                id: heavyPlotPanel
                anchors.fill: parent
                anchors.margins: 8
                rows: root.plotDataRowsCached
                overlayRows: root.plotOverlayRows
                overlayLegend: qsTr("拟合")
                includeResidualsTab: root.showResidualsTab
                showFrequency: false
                plotDataReady: root.plotDataReady
                suspendPaint: root.uiBlocked
                maxPlotPoints: root.maxPlotPoints
                Component.onCompleted: {
                    root.heavyLog("plotPanel Component.onCompleted rows=" + rows.length
                                 + " overlay=" + overlayRows.length + " ready=" + plotDataReady)
                }
                onPlotDataReadyChanged: {
                    if (plotDataReady)
                        root.heavyLog("plotPanel plotDataReady=true")
                }
            }
        }
    }

}
