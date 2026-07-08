pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.EIS 1.0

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
    property var fitMarkerRows: []
    property var dataSetSummaries: []
    property var fitSummaries: []
    property string activeDataSetUuid: ""
    property string activeFitUuid: ""
    property var activeFitResult: ({})
    property var parameterRowsCache: []
    property int fitOutputRevision: 0
    property var defaultSettings: ({})
    property string fitStatistics: ""
    property string errorMessage: ""
    property bool busy: false

    signal performFitRequested(var settings)
    signal refreshFitResultsRequested()
    signal prepareHeavyPlotsRequested()
    signal dataSetSelected(string uuid)
    signal fitResultSelected(string uuid)
    signal deleteFitRequested(string fitUuid)
    signal applyFitSettingsRequested(var settings)
    signal copyOutputRequested(int outputIndex)
    signal batchFitRequested(var uuids)
    signal applyFitMaskRequested()

    property string fitValidityMessage: ""

    readonly property int sidebarWidth: 400
    readonly property int formLabelWidth: 56
    readonly property int formControlHeight: 30
    /** 5 grid rows + action row + margins/spacing */
    readonly property int fitSettingsPanelHeight: 268
    readonly property int cdcEditButtonWidth: 50
    readonly property int circuitPreviewHeight: 220
    readonly property var outputLabels: EisService.fitSimOutputLabels(true)
    readonly property var methodLabels: [
        qsTr("自动 (LM)"), qsTr("Levenberg-Marquardt"),
        qsTr("最小二乘 (LM)"), qsTr("BFGS (LM)")
    ]
    readonly property var weightLabels: [
        qsTr("自动"), qsTr("比例"), qsTr("模值"), qsTr("均匀"), qsTr("Boukamp")
    ]
    readonly property var methodValues: ["auto", "leastsq", "least_squares", "bfgs"]
    readonly property var weightValues: ["auto", "proportional", "modulus", "unity", "boukamp"]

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
    /** Right panel: DearEIS — circuit on top; plot tabs always visible (like simulation). */
    property bool heavyResultsEnabled: false
    property bool plotDataReady: false
    property bool showPlotLegend: false
    readonly property string plotEmptyMessage: root.uiBlocked
        ? qsTr("正在拟合…")
        : qsTr("执行拟合后显示 Nyquist/Bode 图")
    property var plotOverlayRows: []
    property var plotOverlayMarkerRows: []
    property bool showResidualsTab: false
    property var _pendingPerformFitSettings: null
    /** Blocks fitting UI without EisService.busy (busyChanged crashes primary-host during performFit). */
    property bool localFitBusy: false
    readonly property bool uiBlocked: root.localFitBusy || root.busy
    readonly property string displayedPlotEmptyMessage: root.errorMessage.length > 0
        ? root.errorMessage : root.plotEmptyMessage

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
    /** 0 = no decimation (DearEIS draws full interpolated curves). */
    readonly property int maxPlotPoints: 0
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

    function refreshFitValidityMessage() {
        if (activeDataSetUuid.length === 0 || activeFitUuid.length === 0) {
            fitValidityMessage = ""
            return
        }
        fitValidityMessage = EisService.fitValidityWarning(activeDataSetUuid, activeFitUuid)
    }

    function openBatchFitDialog() {
        batchFitDialog.dataSetSummaries = dataSetSummaries
        batchFitDialog.fitSettings = fitSettings
        batchFitDialog.openBatch()
    }

    onActiveDataSetUuidChanged: refreshFitValidityMessage()

    EisFittingTableLogic {
        id: tableLogic
        host: root
    }

    EisFittingHeavyPlotLogic {
        id: heavyPlotLogic
        host: root
    }

    property int _fitUiStep: 0

    function cappedRowsForPlot(src) {
        var list = src || []
        var maxPts = root.maxPlotPoints
        if (maxPts <= 0 || list.length <= maxPts)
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

    function heavyLog(msg) { heavyPlotLogic.heavyLog(msg) }
    function beginShowHeavyPlots() { heavyPlotLogic.beginShowHeavyPlots() }
    function refreshHeavyPlotsInPlace() { heavyPlotLogic.refreshHeavyPlotsInPlace() }
    function showHeavyPlotsAfterFit() { heavyPlotLogic.showHeavyPlotsAfterFit() }
    function stopHeavyPanelTimers() { heavyPlotLogic.stopHeavyPanelTimers() }
    function teardownHeavyPanel() { heavyPlotLogic.teardownHeavyPanel() }

    function defaultFitSettings() {
        return {
            cdc: defaultSettings.cdc || "R(RQ)(RQ)",
            method: defaultSettings.method || "auto",
            weight: defaultSettings.weight || "auto",
            max_nfev: defaultSettings.max_nfev !== undefined ? defaultSettings.max_nfev : 1000,
            timeout: defaultSettings.timeout !== undefined ? defaultSettings.timeout : 0
        }
    }

    function persistFitSettings() {
        applyFitSettingsRequested({
            cdc: fitSettings.cdc,
            method: fitSettings.method,
            weight: fitSettings.weight,
            max_nfev: fitSettings.max_nfev,
            timeout: fitSettings.timeout
        })
    }

    /** DearEIS SettingsMenu.parse_cdc — validate and sync CDC field. */
    function parseCdcField() {
        var text = fittingSidebar.cdcField.text.trim()
        if (text.length === 0)
            return false
        if (!EisService.validateCdc(text))
            return false
        root.fitSettings.cdc = text
        fittingSidebar.cdcField.text = text
        if (root.activeFitUuid.length === 0) {
            root.circuitPreviewCdcText = text
            EisService.scheduleCircuitPreviewLayout(text)
        }
        root.persistFitSettings()
        return true
    }

    /** DearEIS FittingTab.show_circuit_editor */
    function showCircuitEditor() {
        if (!EisService.cppCircuitEditorEnabled)
            return
        var cdc = root.fitSettings.cdc || fittingSidebar.cdcField.text || ""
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
        fittingSidebar.cdcField.text = text
        root.circuitPreviewCdcText = text
        EisService.scheduleCircuitPreviewLayout(text)
        root.persistFitSettings()
    }

    function restoreCircuitPreviewAfterEditor() {
        var restore = root._cdcBeforeCircuitEditor || root.fitSettings.cdc || ""
        if (restore.length > 0)
            EisService.scheduleCircuitPreviewLayout(restore)
    }

    property string _cdcBeforeCircuitEditor: ""

    function formatNum(n, digits) { return tableLogic.formatNum(n, digits) }
    function parameterTableRows() { return tableLogic.parameterTableRows() }
    function statisticsTableRows() { return tableLogic.statisticsTableRows() }
    function methodLabelFor(value) { return tableLogic.methodLabelFor(value) }
    function weightLabelFor(value) { return tableLogic.weightLabelFor(value) }
    function settingsTableRows() { return tableLogic.settingsTableRows() }
    function refreshResultTables() { tableLogic.refreshResultTables() }

    /** DearEIS select_fit_result: circuit_preview.update(parse_cdc(fit.settings.cdc)). */
    function updateCircuitPreviewCdcText() {
        if (root.activeFitUuid.length > 0 && root.activeFitResult && root.activeFitResult.settings
                && root.activeFitResult.settings.cdc
                && String(root.activeFitResult.settings.cdc).length > 0) {
            circuitPreviewCdcText = String(root.activeFitResult.settings.cdc)
            return
        }
        circuitPreviewCdcText = fitSettings.cdc || ""
    }

    function syncFitComboIndexOnly() { tableLogic.syncFitComboIndexOnly() }
    function rebuildFitComboLabelsOnly() { tableLogic.rebuildFitComboLabelsOnly() }
    function applyFitOutputFromRevision() { fittingSidebar.applyFitOutputFromRevision() }
    function refreshComboModels() { tableLogic.refreshComboModels() }
    function syncMethodWeightIndices() { tableLogic.syncMethodWeightIndices() }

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
        fittingSidebar.maxNfevField.text = String(parseNonNegativeInt(fitSettings.max_nfev, 1000, 1000000))
        fittingSidebar.timeoutField.text = String(parseNonNegativeInt(fitSettings.timeout, 0, 86400))
    }

    function commitNumericFitFields() {
        var maxNfev = parseNonNegativeInt(fittingSidebar.maxNfevField.text, fitSettings.max_nfev || 1000, 1000000)
        var timeout = parseNonNegativeInt(fittingSidebar.timeoutField.text, fitSettings.timeout || 0, 86400)
        fitSettings.max_nfev = maxNfev
        fitSettings.timeout = timeout
        fittingSidebar.maxNfevField.text = String(maxNfev)
        fittingSidebar.timeoutField.text = String(timeout)
        persistFitSettings()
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
        fittingSidebar.cdcField.text = fitSettings.cdc
        syncNumericFitFields()
        syncMethodWeightIndices()
        updateCircuitPreviewCdcText()
    }

    function applyFittedValuesAsInitial() {
        if (!activeFitResult || Object.keys(activeFitResult).length === 0)
            return
        var fittedCdc = activeFitResult.extended_cdc || activeFitResult.cdc || fitSettings.cdc
        fitSettings = {
            cdc: String(fittedCdc),
            method: fitSettings.method,
            weight: fitSettings.weight,
            max_nfev: fitSettings.max_nfev,
            timeout: fitSettings.timeout
        }
        fittingSidebar.cdcField.text = fitSettings.cdc
        circuitPreviewCdcText = fitSettings.cdc
        applyFitSettingsRequested(fitSettings)
        EisService.scheduleCircuitPreviewLayout(fitSettings.cdc)
    }

    readonly property bool hasFitResult: activeFitUuid.length > 0

    Component.onCompleted: Qt.callLater(function() {
        fitSettings = defaultFitSettings()
        fittingSidebar.cdcField.text = fitSettings.cdc
        syncNumericFitFields()
        syncMethodWeightIndices()
        refreshComboModels()
        root.refreshPlotRowCaches()
        root.updateCircuitPreviewCdcText()
        root.refreshFitValidityMessage()
        if (root.hasFitResult) {
            fittingSidebar.restartFitRevisionUiTimer()
            if (!root.uiBlocked)
                Qt.callLater(root.showHeavyPlotsAfterFit)
        }
    })

    onFitOutputRevisionChanged: {
        refreshFitValidityMessage()
        if (root.fitOutputRevision > 0) {
            fittingSidebar.restartFitRevisionUiTimer()
            if (root.hasFitResult && !root.uiBlocked)
                Qt.callLater(root.showHeavyPlotsAfterFit)
        }
    }

    /** Suspend Canvas paint (uiBlocked) instead of unloading Loader — same path for EC_EIS_AUTOTEST. */
    function triggerExecuteFit() {
        root.errorMessage = ""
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
        function onErrorOccurred(message) {
            root.errorMessage = String(message || EisService.lastError || "Fitting failed")
            if (root.localFitBusy)
                root.localFitBusy = false
        }
    }

    onActiveFitUuidChanged: {
        Qt.callLater(root.updateCircuitPreviewCdcText)
        refreshFitValidityMessage()
        if (root.activeFitUuid.length > 0 && !root.uiBlocked)
            Qt.callLater(root.showHeavyPlotsAfterFit)
    }
    onActiveFitResultChanged: Qt.callLater(root.updateCircuitPreviewCdcText)

    onDataRowsChanged: root.refreshPlotRowCaches()

    onFitRowsChanged: {
        if (root.plotDataReady && root.heavyResultsEnabled && !root.uiBlocked
                && root.fitRows && root.fitRows.length > 0) {
            root.plotOverlayRows = root.cappedRowsForPlot(root.fitRows)
            root.plotOverlayMarkerRows = root.cappedRowsForPlot(root.fitMarkerRows)
        }
    }

    onFitMarkerRowsChanged: {
        if (root.plotDataReady && root.heavyResultsEnabled && !root.uiBlocked
                && root.fitMarkerRows && root.fitMarkerRows.length > 0)
            root.plotOverlayMarkerRows = root.cappedRowsForPlot(root.fitMarkerRows)
    }

    onHeavyResultsEnabledChanged: heavyPlotLogic.onHeavyResultsEnabledChanged()

    Rectangle {
        anchors.fill: parent
        color: Theme.inesaHomeContentBg

        ColumnLayout {
            anchors.fill: parent
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.topMargin: 16
                spacing: 16

                EisFittingSidebar {
                    id: fittingSidebar
                    host: root
                }

                EisFittingPlotSection {
                    host: root
                }
            }

            EisHowToUseFooter {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.bottomMargin: 12
                title: qsTr("如何使用：拟合")
                bullets: [
                    qsTr("在「电路」输入 CDC 表达式（如 R(RQ)(RQ)），或点「编辑」打开电路编辑器拖拽搭建。"),
                    qsTr("选择「方法」（自动 / LM / 最小二乘 / BFGS）与「权重」（自动 / 比例 / 模值 / 均匀 / Boukamp）。"),
                    qsTr("点「执行」对当前数据集拟合；图中「数据」散点 + 「拟合」曲线 + 残差页可切换查看。"),
                    qsTr("在「数据集」下拉切换数据集，「结果」下拉切换不同拟合结果，「输出」可复制 CDC / SymPy / LaTeX。"),
                    qsTr("「最大函数求值次数」「超时」用于限制迭代；数据集中 Mask 勾选的点会从拟合中排除。")
                ]
            }
        }
    }

    TextMetrics {
        id: editCdcTextMetrics
        text: qsTr("编辑")
        font.pixelSize: Theme.fontSizeSmall
    }

    EisCircuitEditorDialog {
        id: circuitEditorDialog
        parent: root
        darkTheme: false
        onAccepted: function(cdc) { root.acceptCircuit(cdc) }
        onRejected: root.restoreCircuitPreviewAfterEditor()
    }

    EisBatchFitDialog {
        id: batchFitDialog
        popupParent: root
        onBatchAccepted: function(uuids) {
            root.commitNumericFitFields()
            root.batchFitRequested(uuids)
        }
    }

}
