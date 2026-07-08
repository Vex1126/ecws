import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.EIS 1.0

Item {
    id: root

    property var theme: null
    property var dataRows: []
    property var simulationRows: []
    property var simulationMarkerRows: []
    property var dataSetSummaries: []
    property var simulationSummaries: []
    property string activeDataSetUuid: ""
    property var activeSimulationResult: ({})
    property var defaultSettings: ({})
    property bool busy: false

    signal performSimulationRequested(var settings)
    signal dataSetSelected(string uuid)
    signal simulationResultSelected(string uuid)
    signal deleteSimulationRequested(string uuid)
    signal applySimulationSettingsRequested(var settings)
    signal loadSimulationAsDataSetRequested(string uuid, real noisePct)

    property var simulationSettings: ({
        cdc: "R(RQ)(RQ)",
        basic_cdc: "R(RQ)(RQ)",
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
    /** 2 combo rows + output row + card chrome (aligned with fitting results panel). */
    readonly property int simResultsPanelHeight: 192

    property int outputComboIndex: 0
    signal copyOutputRequested(int outputIndex)
    readonly property var outputLabels: EisService.fitSimOutputLabels(false)
    readonly property int circuitPreviewHeight: 220
    readonly property bool plotDataReady: (root.simulationRows || []).length > 0
    /** Default on after Execute — matches fitting/simulation mockups. */
    property bool showPlotLegend: false
    property real defaultNoisePct: 0

    /** CDC string driving EisCircuitPreview (mirrors simulationSettings.cdc). */
    property string circuitPreviewCdcText: simulationSettings.basic_cdc
                                           || simulationSettings.cdc || ""

    function defaultSimulationSettings() {
        var cdc = defaultSettings.basic_cdc || defaultSettings.cdc || "R([RW]C)"
        return {
            cdc: defaultSettings.cdc || cdc,
            basic_cdc: defaultSettings.basic_cdc || defaultSettings.cdc || cdc,
            min_frequency: defaultSettings.min_frequency !== undefined ? defaultSettings.min_frequency : 0.01,
            max_frequency: defaultSettings.max_frequency !== undefined ? defaultSettings.max_frequency : 1e5,
            num_per_decade: defaultSettings.num_per_decade !== undefined ? defaultSettings.num_per_decade : 1
        }
    }

    function persistSimulationSettings() {
        applySimulationSettingsRequested({
            cdc: simulationSettings.cdc,
            basic_cdc: simulationSettings.basic_cdc || simulationSettings.cdc,
            min_frequency: simulationSettings.min_frequency,
            max_frequency: simulationSettings.max_frequency,
            num_per_decade: simulationSettings.num_per_decade
        })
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

    // DearEIS simulation editor uses the simulation frequency settings as
    // hidden marker frequencies when no experimental data set is supplied.
    function circuitEditorFrequencyRows() {
        var fmin = Math.max(1e-12, Number(root.simulationSettings.min_frequency || 0.01))
        var fmax = Math.max(fmin, Number(root.simulationSettings.max_frequency || 10000))
        var perDecade = Math.max(1, Number(root.simulationSettings.num_per_decade || 10))
        var logMin = Math.log(fmin) / Math.LN10
        var logMax = Math.log(fmax) / Math.LN10
        var count = Math.max(2, Math.ceil((logMax - logMin) * perDecade) + 1)
        var rows = []
        for (var i = 0; i < count; ++i) {
            var t = count > 1 ? i / (count - 1) : 0
            rows.push({
                freq: Math.pow(10, logMax + t * (logMin - logMax)),
                hidden: true
            })
        }
        return rows
    }

    function showCircuitEditor() {
        if (!EisService.cppCircuitEditorEnabled)
            return
        var cdc = root.simulationSettings.cdc || simulationContent.cdcText || ""
        var previewFrequencies = root.circuitEditorFrequencyRows()
        EisService.prepareCircuitEditor(cdc, previewFrequencies,
                                        root.simulationSettings.num_per_decade || 10)
        circuitEditorDialog.initialCdc = cdc
        circuitEditorDialog.hasExperimentalData = root.dataRows.length > 0
        circuitEditorDialog.previewDataRows = previewFrequencies
        circuitEditorDialog.open()
    }

    function acceptCircuit(cdc) {
        var text = (cdc || "").trim()
        if (text.length === 0)
            return
        if (!EisService.validateCdc(text))
            return
        var extended = String(circuitEditorDialog.editor.extendedCdc || text).trim()
        root.simulationSettings = Object.assign({}, root.simulationSettings, {
            cdc: extended,
            basic_cdc: text
        })
        syncSettingsFields()
        root.circuitPreviewCdcText = text
        EisService.scheduleCircuitPreviewLayout(text)
        root.persistSimulationSettings()
    }

    function parseNumPerDecade(text, fallback) {
        var n = parseInt(String(text).trim(), 10)
        if (isNaN(n))
            n = fallback !== undefined ? fallback : 10
        return Math.max(1, Math.min(100, n))
    }

    function syncSettingsFields() {
        _syncingSettingsFields = true
        simulationContent.cdcText = simulationSettings.basic_cdc || simulationSettings.cdc || ""
        simulationContent.maxFreqText = String(simulationSettings.max_frequency)
        simulationContent.minFreqText = String(simulationSettings.min_frequency)
        simulationContent.pointsPerDecadeText = String(simulationSettings.num_per_decade)
        _syncingSettingsFields = false
    }

    Component.onCompleted: {
        simulationSettings = defaultSimulationSettings()
        syncSettingsFields()
        circuitPreviewCdcText = simulationSettings.basic_cdc || simulationSettings.cdc || ""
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

    function activeSimulationIndex() {
        var activeUuid = activeSimulationResult && activeSimulationResult.uuid
                ? String(activeSimulationResult.uuid) : ""
        var summaries = simulationSummaries || []
        for (var i = 0; i < summaries.length; ++i) {
            if (String(summaries[i].uuid) === activeUuid)
                return i
        }
        return summaries.length > 0 ? 0 : -1
    }

    function applyActiveSimulationSettings() {
        if (!activeSimulationResult || !activeSimulationResult.settings)
            return
        var s = activeSimulationResult.settings
        simulationSettings = {
            cdc: s.cdc || simulationSettings.cdc,
            basic_cdc: s.basic_cdc || s.cdc || simulationSettings.basic_cdc
                       || simulationSettings.cdc,
            min_frequency: Number(s.min_frequency),
            max_frequency: Number(s.max_frequency),
            num_per_decade: parseNumPerDecade(s.num_per_decade, 10)
        }
        syncSettingsFields()
        circuitPreviewCdcText = simulationSettings.basic_cdc || simulationSettings.cdc
        applySimulationSettingsRequested(simulationSettings)
        EisService.scheduleCircuitPreviewLayout(circuitPreviewCdcText)
    }

    function openLoadAsDataSetDialog() {
        if (!activeSimulationResult || !activeSimulationResult.uuid)
            return
        noisePctField.text = String(root.defaultNoisePct)
        noiseDialog.open()
        noisePctField.forceActiveFocus()
        noisePctField.selectAll()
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
        return []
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

    Dialog {
        id: noiseDialog
        parent: root
        anchors.centerIn: parent
        modal: true
        title: qsTr("添加噪声")
        standardButtons: Dialog.NoButton
        onClosed: noisePctField.focus = false

        function acceptNoise() {
            var noise = Number(noisePctField.text)
            if (!isFinite(noise) || noise < 0)
                noise = 0
            noise = Math.min(100, noise)
            root.defaultNoisePct = noise
            root.loadSimulationAsDataSetRequested(String(root.activeSimulationResult.uuid), noise)
            close()
        }

        ColumnLayout {
            width: 300
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Label {
                    text: qsTr("噪声标准差")
                    font.pixelSize: 12
                }
                Item { Layout.fillWidth: true }
                Label {
                    text: qsTr("% × |Z|")
                    font.pixelSize: 12
                    color: Theme.textSecondary
                }
            }

            TextField {
                id: noisePctField
                Layout.fillWidth: true
                implicitHeight: root.formControlHeight
                inputMethodHints: Qt.ImhFormattedNumbersOnly
                validator: DoubleValidator { bottom: 0; top: 100; decimals: 6 }
                placeholderText: "0"
                onAccepted: noiseDialog.acceptNoise()
            }

            Label {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                font.pixelSize: 11
                color: Theme.textSecondary
                text: qsTr("在阻抗实部与虚部上分别加入均值为 0、标准差为 % × |Z| 的高斯噪声；0 表示不加噪声。")
            }

            Button {
                Layout.fillWidth: true
                text: qsTr("继续")
                highlighted: true
                onClicked: noiseDialog.acceptNoise()
            }
        }
    }
}
