import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.EIS 1.0

Item {
    id: root

    property var theme: null
    property var dataRows: []
    property var simulationRows: []
    property var dataSetSummaries: []
    property var simulationSummaries: []
    property string activeDataSetUuid: ""
    property var activeSimulationResult: ({})
    property var defaultSettings: ({})
    property bool busy: false

    signal performSimulationRequested(var settings)
    signal dataSetSelected(string uuid)

    property var simulationSettings: ({
        cdc: "R(RQ)(RQ)",
        min_frequency: 0.01,
        max_frequency: 10000,
        num_per_decade: 10
    })

    property bool _syncingSettingsFields: false
    readonly property int sidebarWidth: 400
    readonly property int formControlHeight: 30
    readonly property int cdcEditButtonWidth: 50
    /** 4 grid rows + action row + card chrome (aligned with fitting fitSettingsPanelHeight − 1 row). */
    readonly property int simSettingsPanelHeight: 236
    /** 2 combo rows + card chrome (aligned with fitting results panel, 1 fewer row). */
    readonly property int simResultsPanelHeight: 118
    readonly property int circuitPreviewHeight: 220
    readonly property bool plotDataReady: (root.simulationRows || []).length > 0
    /** Default on after Execute — matches fitting/simulation mockups. */
    property bool showPlotLegend: false

    /** CDC string driving EisCircuitPreview (mirrors simulationSettings.cdc). */
    property string circuitPreviewCdcText: simulationSettings.cdc || ""

    function defaultSimulationSettings() {
        return {
            cdc: defaultSettings.cdc || "R(RQ)(RQ)",
            min_frequency: defaultSettings.min_frequency !== undefined ? defaultSettings.min_frequency : 0.01,
            max_frequency: defaultSettings.max_frequency !== undefined ? defaultSettings.max_frequency : 10000,
            num_per_decade: defaultSettings.num_per_decade !== undefined ? defaultSettings.num_per_decade : 10
        }
    }

    function cappedRowsForPlot(rows) {
        var out = []
        var list = rows || []
        var maxN = 400
        if (list.length <= maxN)
            return list
        var step = Math.max(1, Math.floor(list.length / maxN))
        for (var i = 0; i < list.length; i += step)
            out.push(list[i])
        return out
    }

    function showCircuitEditor() {
        if (!EisService.cppCircuitEditorEnabled)
            return
        var cdc = root.simulationSettings.cdc || simulationContent.cdcText || ""
        EisService.prepareCircuitEditor(cdc, root.cappedRowsForPlot(root.dataRows), root.simulationSettings.num_per_decade || 10)
        circuitEditorDialog.initialCdc = cdc
        circuitEditorDialog.hasExperimentalData = root.dataRows.length > 0
        circuitEditorDialog.previewDataRows = root.cappedRowsForPlot(root.dataRows)
        circuitEditorDialog.open()
    }

    function acceptCircuit(cdc) {
        var text = (cdc || "").trim()
        if (text.length === 0)
            return
        if (!EisService.validateCdc(text))
            return
        root.simulationSettings = Object.assign({}, root.simulationSettings, { cdc: text })
        syncSettingsFields()
        root.circuitPreviewCdcText = text
        EisService.scheduleCircuitPreviewLayout(text)
    }

    function parseNumPerDecade(text, fallback) {
        var n = parseInt(String(text).trim(), 10)
        if (isNaN(n))
            n = fallback !== undefined ? fallback : 10
        return Math.max(1, Math.min(100, n))
    }

    function syncSettingsFields() {
        _syncingSettingsFields = true
        simulationContent.cdcText = simulationSettings.cdc || ""
        simulationContent.maxFreqText = String(simulationSettings.max_frequency)
        simulationContent.minFreqText = String(simulationSettings.min_frequency)
        simulationContent.pointsPerDecadeText = String(simulationSettings.num_per_decade)
        _syncingSettingsFields = false
    }

    Component.onCompleted: {
        simulationSettings = defaultSimulationSettings()
        syncSettingsFields()
        circuitPreviewCdcText = simulationSettings.cdc || ""
        if (circuitPreviewCdcText.length > 0)
            EisService.scheduleCircuitPreviewLayout(circuitPreviewCdcText)
    }

    function dataSetComboLabels() {
        var out = []
        var summaries = dataSetSummaries || []
        for (var i = 0; i < summaries.length; ++i) {
            var d = summaries[i]
            out.push((d && (d.label || d.name)) ? (d.label || d.name) : "")
        }
        return out
    }

    function simulationComboLabels() {
        var out = []
        var sims = simulationSummaries || []
        for (var i = 0; i < sims.length; ++i) {
            var s = sims[i]
            var cdc = s && s.cdc ? s.cdc : ""
            var ts = s && s.timestamp ? String(s.timestamp) : ""
            out.push(cdc.length > 0 ? cdc + " (" + ts + ")" : qsTr("仿真结果"))
        }
        return out
    }

    function activeDatasetIndex() {
        var summaries = dataSetSummaries || []
        for (var i = 0; i < summaries.length; ++i) {
            if (summaries[i].uuid === activeDataSetUuid)
                return i
        }
        return summaries.length > 0 ? 0 : -1
    }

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
        var params = activeSimulationResult.parameters
        if (params) {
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
                    rows.push({
                        element: elem,
                        parameter: sym,
                        value: formatNum(p.value, 4) + (p.unit ? " " + p.unit : "")
                    })
                }
            }
            return rows
        }
        return [
            { element: "R_s", parameter: "R", value: "100 Ω" },
            { element: "R_ct", parameter: "R", value: "250 Ω" },
            { element: "CPE", parameter: "T", value: "1.20e-5 F·s^(α-1)" },
            { element: "CPE", parameter: "P", value: "0.87" }
        ]
    }

    function settingsSummaryRows() {
        var sim = activeSimulationResult
        var s = sim && sim.settings ? sim.settings : simulationSettings
        return [
            { label: qsTr("电路"), value: s.cdc || simulationSettings.cdc },
            { label: qsTr("最高频率"), value: formatNum(s.max_frequency !== undefined ? s.max_frequency : simulationSettings.max_frequency, 4) + " Hz" },
            { label: qsTr("最低频率"), value: formatNum(s.min_frequency !== undefined ? s.min_frequency : simulationSettings.min_frequency, 4) + " Hz" },
            { label: qsTr("每十倍频程点数"), value: String(s.num_per_decade !== undefined ? s.num_per_decade : simulationSettings.num_per_decade) }
        ]
    }

    EisSimulationContent {
        id: simulationContent
        anchors.fill: parent
        host: root
    }

    EisCircuitEditorDialog {
        id: circuitEditorDialog
        parent: root
        darkTheme: false
        onAccepted: function(cdc) { root.acceptCircuit(cdc) }
    }
}
