import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.EIS 1.0
import "../components" as EisComp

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
        var cdc = root.simulationSettings.cdc || cdcField.text || ""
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
        cdcField.text = simulationSettings.cdc || ""
        maxFreqField.text = String(simulationSettings.max_frequency)
        minFreqField.text = String(simulationSettings.min_frequency)
        pointsPerDecadeField.text = String(simulationSettings.num_per_decade)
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

    component LightField: TextField {
        Layout.fillWidth: true
        implicitHeight: root.formControlHeight
        color: Theme.textPrimary
        placeholderTextColor: Theme.textDisabled
        background: Rectangle {
            radius: 4
            color: "#FFFFFF"
            border.color: "#D1D9E5"
        }
    }

    component SectionCard: Rectangle {
        id: card
        property string title: ""
        /** >0 fixes card height (fitting-page style); 0 sizes from content. */
        property int panelHeight: 0
        default property alias content: cardBody.data
        Layout.fillWidth: true
        Layout.preferredHeight: panelHeight > 0 ? panelHeight : (cardBody.implicitHeight + 24)
        Layout.minimumHeight: panelHeight > 0 ? panelHeight - 16 : implicitHeight
        radius: Theme.radiusSmall
        color: "#F8FAFD"
        border.color: "#E2E8F0"
        border.width: 1

        ColumnLayout {
            id: cardBody
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10

            Label {
                visible: card.title.length > 0
                text: card.title
                color: Theme.textPrimary
                font.pixelSize: 13
                font.weight: Font.Medium
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.inesaHomeContentBg

        RowLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 20

            Rectangle {
                Layout.preferredWidth: root.sidebarWidth
                Layout.minimumWidth: 360
                Layout.fillHeight: true
                radius: Theme.radiusMedium
                color: "#FFFFFF"
                border.color: "#DCE3EB"
                border.width: 1

                ScrollView {
                    anchors.fill: parent
                    anchors.margins: 12
                    clip: true
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

                    ColumnLayout {
                        width: parent.width
                        spacing: 12

                        SectionCard {
                            title: qsTr("仿真设置")
                            panelHeight: root.simSettingsPanelHeight

                            GridLayout {
                                columns: 2
                                columnSpacing: 10
                                rowSpacing: 10
                                Layout.fillWidth: true

                                Label { text: qsTr("电路"); color: Theme.textSecondary; font.pixelSize: 12 }
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8
                                    LightField {
                                        id: cdcField
                                        Layout.fillWidth: true
                                        placeholderText: qsTr("例如 R(RQ)(RQ)")
                                        onTextChanged: {
                                            if (root._syncingSettingsFields || text === root.simulationSettings.cdc)
                                                return
                                            root.simulationSettings = Object.assign({}, root.simulationSettings, { cdc: text })
                                            root.circuitPreviewCdcText = text
                                            if (text.length > 0)
                                                EisService.scheduleCircuitPreviewLayout(text)
                                        }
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

                                Label { text: qsTr("最高频率 (Hz)"); color: Theme.textSecondary; font.pixelSize: 12 }
                                LightField {
                                    id: maxFreqField
                                    inputMethodHints: Qt.ImhFormattedNumbersOnly
                                    onTextChanged: {
                                        if (root._syncingSettingsFields)
                                            return
                                        var v = parseFloat(text)
                                        if (isNaN(v))
                                            v = 10000
                                        if (v === root.simulationSettings.max_frequency)
                                            return
                                        root.simulationSettings = Object.assign({}, root.simulationSettings,
                                            { max_frequency: v })
                                    }
                                }

                                Label { text: qsTr("最低频率 (Hz)"); color: Theme.textSecondary; font.pixelSize: 12 }
                                LightField {
                                    id: minFreqField
                                    inputMethodHints: Qt.ImhFormattedNumbersOnly
                                    onTextChanged: {
                                        if (root._syncingSettingsFields)
                                            return
                                        var v = parseFloat(text)
                                        if (isNaN(v))
                                            v = 0.01
                                        if (v === root.simulationSettings.min_frequency)
                                            return
                                        root.simulationSettings = Object.assign({}, root.simulationSettings,
                                            { min_frequency: v })
                                    }
                                }

                                Label { text: qsTr("每十倍频程点数"); color: Theme.textSecondary; font.pixelSize: 12 }
                                LightField {
                                    id: pointsPerDecadeField
                                    inputMethodHints: Qt.ImhDigitsOnly
                                    onTextChanged: {
                                        if (root._syncingSettingsFields)
                                            return
                                        var v = root.parseNumPerDecade(text, root.simulationSettings.num_per_decade)
                                        if (v === root.simulationSettings.num_per_decade)
                                            return
                                        root.simulationSettings = Object.assign({}, root.simulationSettings,
                                            { num_per_decade: v })
                                    }
                                    onEditingFinished: {
                                        var v = root.parseNumPerDecade(text, root.simulationSettings.num_per_decade)
                                        if (v !== root.simulationSettings.num_per_decade)
                                            root.simulationSettings = Object.assign({}, root.simulationSettings,
                                                { num_per_decade: v })
                                        text = String(v)
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.preferredHeight: root.formControlHeight + 4
                                spacing: 8

                                Button {
                                    Layout.fillWidth: true
                                    text: qsTr("执行")
                                    implicitHeight: root.formControlHeight
                                    enabled: !root.busy
                                    onClicked: {
                                        var settings = {
                                            cdc: root.simulationSettings.cdc,
                                            min_frequency: root.simulationSettings.min_frequency,
                                            max_frequency: root.simulationSettings.max_frequency,
                                            num_per_decade: root.simulationSettings.num_per_decade
                                        }
                                        root.showPlotLegend = true
                                        Qt.callLater(function() {
                                            root.performSimulationRequested(settings)
                                        })
                                    }
                                }
                                Button {
                                    Layout.fillWidth: true
                                    text: qsTr("重置")
                                    implicitHeight: root.formControlHeight
                                    onClicked: {
                                        root.simulationSettings = root.defaultSimulationSettings()
                                        root.syncSettingsFields()
                                    }
                                }
                            }
                        }

                        SectionCard {
                            title: qsTr("数据与结果")
                            panelHeight: root.simResultsPanelHeight

                            GridLayout {
                                columns: 2
                                columnSpacing: 10
                                rowSpacing: 10
                                Layout.fillWidth: true

                                Label { text: qsTr("数据集"); color: Theme.textSecondary; font.pixelSize: 12 }
                                ComboBox {
                                    Layout.fillWidth: true
                                    implicitHeight: root.formControlHeight
                                    topPadding: 0
                                    bottomPadding: 0
                                    model: root.dataSetComboLabels()
                                    currentIndex: Math.max(0, root.activeDatasetIndex())
                                    onActivated: {
                                        var summaries = root.dataSetSummaries || []
                                        if (currentIndex >= 0 && currentIndex < summaries.length)
                                            root.dataSetSelected(summaries[currentIndex].uuid)
                                    }
                                }

                                Label { text: qsTr("结果"); color: Theme.textSecondary; font.pixelSize: 12 }
                                ComboBox {
                                    Layout.fillWidth: true
                                    implicitHeight: root.formControlHeight
                                    topPadding: 0
                                    bottomPadding: 0
                                    model: root.simulationComboLabels()
                                    enabled: (root.simulationSummaries || []).length > 0
                                }
                            }
                        }

                        SectionCard {
                            title: qsTr("参数")
                            implicitHeight: Math.max(120, paramHeader.height + paramList.contentHeight + 36)

                            ColumnLayout {
                                spacing: 0
                                Layout.fillWidth: true

                                Rectangle {
                                    id: paramHeader
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 32
                                    color: "#EEF2F6"
                                    border.color: "#D5DEE8"
                                    border.width: 1
                                    radius: 4

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8
                                        spacing: 8

                                        Label { Layout.preferredWidth: 72; text: qsTr("元件"); font.pixelSize: 11; color: Theme.textSecondary; font.weight: Font.Medium }
                                        Label { Layout.preferredWidth: 56; text: qsTr("参数"); font.pixelSize: 11; color: Theme.textSecondary; font.weight: Font.Medium }
                                        Label { Layout.fillWidth: true; text: qsTr("数值"); font.pixelSize: 11; color: Theme.textSecondary; font.weight: Font.Medium }
                                    }
                                }

                                ListView {
                                    id: paramList
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: Math.min(180, Math.max(40, count * 30))
                                    clip: true
                                    model: root.parameterTableRows()
                                    delegate: Rectangle {
                                        required property var modelData
                                        required property int index
                                        width: paramList.width
                                        height: 30
                                        color: index % 2 === 0 ? "#FFFFFF" : "#F8FAFD"
                                        border.color: "#E8EDF3"
                                        border.width: 1

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 8
                                            anchors.rightMargin: 8
                                            spacing: 8

                                            Label { Layout.preferredWidth: 72; text: modelData.element; font.pixelSize: 12; color: Theme.textPrimary; elide: Text.ElideRight }
                                            Label { Layout.preferredWidth: 56; text: modelData.parameter; font.pixelSize: 12; color: Theme.textPrimary }
                                            Label { Layout.fillWidth: true; text: modelData.value; font.pixelSize: 12; color: Theme.textPrimary }
                                        }
                                    }
                                }
                            }
                        }

                        SectionCard {
                            title: qsTr("设置摘要")

                            ColumnLayout {
                                spacing: 0
                                Layout.fillWidth: true

                                Rectangle {
                                    id: settingsHeader
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 32
                                    color: "#EEF2F6"
                                    border.color: "#D5DEE8"
                                    border.width: 1
                                    radius: 4

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8
                                        Label { Layout.preferredWidth: 140; text: qsTr("标签"); font.pixelSize: 11; color: Theme.textSecondary; font.weight: Font.Medium }
                                        Label { Layout.fillWidth: true; text: qsTr("数值"); font.pixelSize: 11; color: Theme.textSecondary; font.weight: Font.Medium }
                                    }
                                }

                                ListView {
                                    id: settingsList
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: Math.min(140, Math.max(40, count * 28))
                                    clip: true
                                    model: root.settingsSummaryRows()
                                    delegate: Rectangle {
                                        required property var modelData
                                        required property int index
                                        width: settingsList.width
                                        height: 28
                                        color: index % 2 === 0 ? "#FFFFFF" : "#F8FAFD"
                                        border.color: "#E8EDF3"
                                        border.width: 1

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 8
                                            anchors.rightMargin: 8
                                            Label { Layout.preferredWidth: 140; text: modelData.label; font.pixelSize: 12; color: Theme.textSecondary }
                                            Label { Layout.fillWidth: true; text: modelData.value; font.pixelSize: 12; color: Theme.textPrimary; elide: Text.ElideRight }
                                        }
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                Layout.topMargin: 4

                                Button {
                                    Layout.fillWidth: true
                                    text: qsTr("应用设置")
                                    implicitHeight: 30
                                    enabled: Object.keys(root.activeSimulationResult).length > 0
                                }
                                Button {
                                    Layout.fillWidth: true
                                    text: qsTr("加载为数据集")
                                    implicitHeight: 30
                                    enabled: root.simulationRows.length > 0
                                }
                            }
                        }

                        Item { Layout.preferredHeight: 4 }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Label {
                        text: qsTr("仿真电路")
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

                        ScrollView {
                            id: simCircuitScroll
                            anchors.fill: parent
                            anchors.margins: 8
                            clip: true
                            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                            ScrollBar.vertical.policy: ScrollBar.AsNeeded

                            EisComp.EisCircuitPreview {
                                width: simCircuitScroll.availableWidth
                                viewportMinWidth: simCircuitScroll.availableWidth
                                viewportMinHeight: simCircuitScroll.availableHeight
                                height: scrollContentHeight
                                cdc: root.circuitPreviewCdcText
                                suspendPaint: root.busy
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

                    Item {
                        anchors.fill: parent
                        anchors.margins: 12

                        EisComp.EisPlotPanel {
                            id: simPlotPanel
                            anchors.fill: parent
                            theme: root.theme
                            rows: root.dataRows
                            overlayRows: root.simulationRows
                            overlayLegend: qsTr("仿真")
                            plotDataReady: root.plotDataReady
                            showLegend: root.showPlotLegend
                            suspendPaint: root.busy
                            showFrequency: true
                            emptyPlotMessage: root.busy
                                              ? qsTr("正在仿真…")
                                              : qsTr("点击「执行」后显示 Nyquist/Bode 图")
                        }

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 10
                            visible: !simPlotPanel.hasPlotData
                            width: Math.min(parent.width - 32, 280)

                            SVG {
                                Layout.alignment: Qt.AlignHCenter
                                Layout.preferredWidth: 40
                                Layout.preferredHeight: 40
                                iconName: root.busy ? "activity" : "lineChart"
                                iconColor: Theme.textDisabled
                                strokeWidth: 1.5
                            }

                            Label {
                                Layout.fillWidth: true
                                text: simPlotPanel.emptyPlotMessage
                                color: root.busy ? Theme.textSecondary : Theme.textDisabled
                                font.pixelSize: 13
                                wrapMode: Text.WordWrap
                                horizontalAlignment: Text.AlignHCenter
                            }
                        }
                    }
                }
            }
        }
    }

    EisComp.EisCircuitEditorDialog {
        id: circuitEditorDialog
        parent: root
        darkTheme: false
        onAccepted: function(cdc) { root.acceptCircuit(cdc) }
    }
}
