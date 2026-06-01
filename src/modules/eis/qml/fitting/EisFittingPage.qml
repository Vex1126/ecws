import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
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
    property var defaultSettings: ({})
    property string fitStatistics: ""
    property bool busy: false

    signal performFitRequested(var settings)
    signal editCircuitRequested()
    signal dataSetSelected(string uuid)
    signal fitResultSelected(string uuid)
    signal deleteFitRequested(string fitUuid)
    signal applyFitSettingsRequested(var settings)
    signal copyOutputRequested(int outputIndex)

    readonly property int sidebarWidth: 350
    readonly property int formLabelWidth: 56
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
    property bool circuitPanelReady: false
    property bool plotDataReady: false
    property bool _outputStateRefreshScheduled: false
    property int methodComboIndexCached: 0
    property int weightComboIndexCached: 0
    property string circuitPreviewCdcText: "R(RQ)(RQ)"
    property var parameterRows: []
    property var statisticsRows: []
    property var settingsRows: []

    readonly property bool hasFitResult: activeFitUuid.length > 0
        && activeFitResult && Object.keys(activeFitResult).length > 0

    function defaultFitSettings() {
        return {
            cdc: defaultSettings.cdc || "R(RQ)(RQ)",
            method: defaultSettings.method || "auto",
            weight: defaultSettings.weight || "auto",
            max_nfev: defaultSettings.max_nfev || 1000,
            timeout: defaultSettings.timeout || 0
        }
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
        var fit = activeFitResult
        if (!fit || Object.keys(fit).length === 0)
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
        parameterRows = parameterTableRows()
        statisticsRows = statisticsTableRows()
        settingsRows = settingsTableRows()
    }

    function updateCircuitPreviewCdcText() {
        if (activeFitResult && activeFitResult.cdc && String(activeFitResult.cdc).length > 0)
            circuitPreviewCdcText = String(activeFitResult.cdc)
        else
            circuitPreviewCdcText = fitSettings.cdc || ""
    }

    function applyFitOutputState() {
        if (_outputStateRefreshScheduled)
            return
        _outputStateRefreshScheduled = true
        Qt.callLater(function() {
            root._outputStateRefreshScheduled = false
            root.refreshComboModels()
            root.refreshResultTables()
            root.updateCircuitPreviewCdcText()
            root.plotDataReady = root.hasFitResult
            if (root.hasFitResult) {
                Qt.callLater(function() { root.circuitPanelReady = true })
            } else {
                root.circuitPanelReady = false
            }
        })
    }

    function refreshComboModels() {
        _refreshingCombos = true
        var dsLabels = []
        for (var i = 0; i < dataSetSummaries.length; ++i) {
            var d = dataSetSummaries[i]
            dsLabels.push((d && (d.label || d.name)) ? (d.label || d.name) : "")
        }
        dataSetComboModel = dsLabels

        var fitLabels = []
        for (var j = 0; j < fitSummaries.length; ++j) {
            var f = fitSummaries[j]
            var cdc = f && f.cdc ? String(f.cdc) : ""
            var ts = f && f.timestamp ? String(f.timestamp) : ""
            if (cdc.length > 0)
                fitLabels.push(ts.length > 0 ? cdc + " (" + ts + ")" : cdc)
            else
                fitLabels.push(qsTr("拟合结果"))
        }
        fitComboModel = fitLabels

        for (var di = 0; di < dataSetSummaries.length; ++di) {
            if (dataSetSummaries[di].uuid === activeDataSetUuid) {
                dataSetComboIndex = di
                break
            }
        }
        for (var fi = 0; fi < fitSummaries.length; ++fi) {
            if (fitSummaries[fi].uuid === activeFitUuid) {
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
        maxNfevSpinBox.value = Math.max(0, Number(fitSettings.max_nfev) || 1000)
        timeoutSpinBox.value = Math.max(0, Number(fitSettings.timeout) || 0)
        syncMethodWeightIndices()
    }

    Component.onCompleted: Qt.callLater(function() {
        fitSettings = defaultFitSettings()
        cdcField.text = fitSettings.cdc
        maxNfevSpinBox.value = Math.max(0, Number(fitSettings.max_nfev) || 1000)
        timeoutSpinBox.value = Math.max(0, Number(fitSettings.timeout) || 0)
        syncMethodWeightIndices()
        refreshComboModels()
        applyFitOutputState()
    })

    onDataSetSummariesChanged: refreshComboModels()
    onFitSummariesChanged: applyFitOutputState()
    onActiveFitUuidChanged: applyFitOutputState()
    onActiveFitResultChanged: applyFitOutputState()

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
                        Layout.preferredHeight: 320
                        Layout.minimumHeight: 260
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
                                columnSpacing: 8
                                rowSpacing: 8
                                Layout.fillWidth: true

                                Label { text: qsTr("电路"); color: Theme.textSecondary; font.pixelSize: 12 }
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8
                                    TextField {
                                        id: cdcField
                                        Layout.fillWidth: true
                                        placeholderText: qsTr("例如 R(RQ)(RQ)")
                                        onTextChanged: {
                                            if (text !== root.fitSettings.cdc)
                                                root.fitSettings.cdc = text
                                        }
                                    }
                                    Button {
                                        text: qsTr("编辑")
                                        implicitHeight: 28
                                        onClicked: root.editCircuitRequested()
                                    }
                                }

                                Label { text: qsTr("方法"); color: Theme.textSecondary; font.pixelSize: 12 }
                                ComboBox {
                                    Layout.fillWidth: true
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
                                    model: root.weightLabels
                                    currentIndex: root.weightComboIndexCached
                                    onActivated: {
                                        root.weightComboIndexCached = currentIndex
                                        root.fitSettings.weight = root.weightValues[currentIndex]
                                    }
                                }

                                Label { text: qsTr("最大函数求值次数"); color: Theme.textSecondary; font.pixelSize: 12 }
                                SpinBox {
                                    id: maxNfevSpinBox
                                    Layout.fillWidth: true
                                    from: 0
                                    to: 1000000
                                    onValueChanged: root.fitSettings.max_nfev = value
                                }

                                Label { text: qsTr("超时"); color: Theme.textSecondary; font.pixelSize: 12 }
                                SpinBox {
                                    id: timeoutSpinBox
                                    Layout.fillWidth: true
                                    from: 0
                                    to: 86400
                                    onValueChanged: root.fitSettings.timeout = value
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 34
                                spacing: 8
                                Button {
                                    Layout.preferredWidth: 28
                                    Layout.preferredHeight: 28
                                    text: "?"
                                    flat: true
                                    ToolTip.visible: hovered
                                    ToolTip.text: qsTr("使用当前电路与算法设置对所选数据集执行拟合。")
                                }
                                Button {
                                    Layout.fillWidth: true
                                    text: qsTr("执行")
                                    implicitHeight: 30
                                    enabled: !root.busy && root.dataRows.length > 0
                                    onClicked: {
                                        // Keep performFit off the button click stack (primary-host stack overflow).
                                        var settings = {
                                            cdc: root.fitSettings.cdc,
                                            method: root.fitSettings.method,
                                            weight: root.fitSettings.weight,
                                            max_nfev: root.fitSettings.max_nfev,
                                            timeout: root.fitSettings.timeout
                                        }
                                        Qt.callLater(function() {
                                            root.performFitRequested(settings)
                                        })
                                    }
                                }
                                Button {
                                    Layout.preferredWidth: 72
                                    text: qsTr("重置")
                                    implicitHeight: 30
                                    onClicked: {
                                        root.fitSettings = root.defaultFitSettings()
                                        cdcField.text = root.fitSettings.cdc
                                        root.syncMethodWeightIndices()
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 180
                        Layout.minimumHeight: 148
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
                                Layout.preferredHeight: 32
                                spacing: 8
                                Label { Layout.preferredWidth: root.formLabelWidth; text: qsTr("数据集"); color: Theme.textSecondary; font.pixelSize: 12 }
                                ComboBox {
                                    Layout.fillWidth: true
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
                                Layout.preferredHeight: 32
                                spacing: 8
                                Label { Layout.preferredWidth: root.formLabelWidth; text: qsTr("结果"); color: Theme.textSecondary; font.pixelSize: 12 }
                                ComboBox {
                                    Layout.fillWidth: true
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
                                    Layout.preferredWidth: 52
                                    text: qsTr("删除")
                                    implicitHeight: 28
                                    enabled: root.activeFitUuid.length > 0
                                    onClicked: root.deleteFitRequested(root.activeFitUuid)
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 32
                                spacing: 8
                                Label { Layout.preferredWidth: root.formLabelWidth; text: qsTr("输出"); color: Theme.textSecondary; font.pixelSize: 12 }
                                ComboBox {
                                    Layout.fillWidth: true
                                    model: root.outputLabels
                                    currentIndex: root.outputComboIndex
                                    onActivated: root.outputComboIndex = currentIndex
                                }
                                Button {
                                    Layout.preferredWidth: 52
                                    text: qsTr("复制")
                                    implicitHeight: 28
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
                            parameterRows: root.parameterRows
                            statisticsRows: root.statisticsRows
                            settingsRows: root.settingsRows
                            hasFitResult: root.hasFitResult
                            onApplyFittedAsInitialRequested: root.applyFitSettingsRequested(root.fitSettings)
                            onApplySettingsRequested: {
                                root.syncFitSettingsFromActiveResult()
                                root.applyFitSettingsRequested(root.fitSettings)
                            }
                        }
                    }
                }
            }

            // --- Right: circuit + plots (DearEIS create_plots) ---
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.circuitPreviewHeight
                    Layout.minimumHeight: 160
                    radius: Theme.radiusMedium
                    color: "#FFFFFF"
                    border.color: "#DCE3EB"
                    border.width: 1

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 6

                        Label {
                            text: qsTr("已拟合电路")
                            color: Theme.textPrimary
                            font.pixelSize: 13
                            font.weight: Font.Medium
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Loader {
                                anchors.fill: parent
                                active: root.circuitPanelReady
                                sourceComponent: circuitPreviewComponent
                            }

                            Label {
                                anchors.centerIn: parent
                                width: parent.width - 16
                                visible: !root.circuitPanelReady
                                text: qsTr("执行拟合后显示电路图")
                                color: Theme.textDisabled
                                font.pixelSize: 12
                                wrapMode: Text.WordWrap
                                horizontalAlignment: Text.AlignHCenter
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Theme.radiusMedium
                    color: "#FFFFFF"
                    border.color: "#DCE3EB"
                    border.width: 1

                    EisComp.EisPlotPanel {
                        id: fitPlotPanel
                        anchors.fill: parent
                        anchors.margins: 8
                        rows: root.dataRows
                        overlayRows: root.fitRows
                        overlayLegend: qsTr("拟合")
                        includeResidualsTab: true
                        showFrequency: false
                        plotDataReady: root.plotDataReady
                    }
                }
            }
        }
    }

    Component {
        id: circuitPreviewComponent
        EisComp.EisCircuitPreview {
            cdc: root.circuitPreviewCdcText
        }
    }
}
