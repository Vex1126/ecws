import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.EIS 1.0

/**
 * DearEIS data_sets process dialogs — large modal popups with plot preview.
 */
Item {
    id: root

    property string targetUuid: ""
    property var dataSetSummaries: []
    /** Workspace root — Popup anchors/size (like EisCircuitEditorDialog). */
    property var popupParent: null

    function rowLabel(row) {
        if (!row)
            return ""
        return row.index + ": f = " + Number(row.freq).toExponential(3)
               + " | Re(Z) = " + Number(row.re).toPrecision(4)
               + " | -Im(Z) = " + Number(row.negIm).toPrecision(4)
    }

    function averageReferenceUuid() {
        for (var k in averageSelected) {
            if (averageSelected[k])
                return k
        }
        return ""
    }

    /** Dialog state — must live on root; sidebar controls are inside Loaders. */
    property string averageFilterText: ""
    property string averageLabelText: qsTr("Average")
    property int interpolateNumPointsVal: 5
    property int interpolateIterationsVal: 3
    property bool interpolatePolarVal: true
    property int parallelModeIndex: 0
    property string parallelReText: "0"
    property string parallelNegImText: "0"
    property string parallelCdcText: "R"
    property int subtractModeIndex: 0
    property string subtractReText: "0"
    property string subtractNegImText: "0"
    property string subtractCdcText: "R"
    property int subtractFitIndex: 0
    property int subtractDataSetIndex: 0
    property int toggleFromIndex: 0
    property int toggleToIndex: 0
    property int copyMaskSourceIndex: 0
    property var togglePointLabels: []
    property var toggleOriginalMask: ({})
    property bool toggleExcludeAllPreview: false
    property bool toggleIncludeAllPreview: false

    readonly property int processComboHeight: 32

    function openAverage() {
        averageSelected = {}
        averageFilterText = ""
        averageLabelText = qsTr("Average")
        averagePopup.open()
    }

    function openInterpolate() {
        interpolateNumPointsVal = 5
        interpolateIterationsVal = 3
        interpolatePolarVal = true
        interpolatePopup.open()
    }

    function openParallel() {
        parallelModeIndex = 0
        parallelReText = "0"
        parallelNegImText = "0"
        parallelCdcText = "R"
        parallelPopup.open()
    }

    function openSubtract() {
        subtractModeIndex = 0
        subtractReText = "0"
        subtractNegImText = "0"
        subtractCdcText = "R"
        subtractFitIndex = 0
        subtractDataSetIndex = 0
        refreshSubtractCombos()
        subtractPopup.open()
    }

    function openTogglePoints() {
        togglePopup.open()
    }

    function openCopyMask() {
        refreshCopyMaskSources()
        copyMaskPopup.open()
    }

    property var averageSelected: ({})

    function refreshAverageList() {
        var filter = averageFilterText.trim().toLowerCase()
        var refUuid = averageReferenceUuid()
        var items = []
        for (var i = 0; i < dataSetSummaries.length; ++i) {
            var d = dataSetSummaries[i]
            if (!d || !d.uuid)
                continue
            var label = String(d.label || d.name || "")
            if (filter.length > 0 && label.toLowerCase().indexOf(filter) < 0)
                continue
            var compatible = refUuid.length === 0 || d.uuid === refUuid
                    || EisService.dataSetsShareFrequencies([refUuid, d.uuid])
            items.push({
                uuid: d.uuid,
                label: label,
                compatible: compatible,
                checked: averageSelected[d.uuid] === true
            })
        }
        averageListModel = items
        refreshAveragePreview()
    }

    property var averageListModel: []

    function refreshAveragePreview() {
        var uuids = []
        for (var k in averageSelected) {
            if (averageSelected[k])
                uuids.push(k)
        }
        if (uuids.length === 0) {
            averagePopup.previewRows = []
            averagePopup.previewOverlayRows = []
            return
        }
        var merged = []
        for (var i = 0; i < uuids.length; ++i) {
            var part = EisService.spectrumRowsForDataSetUuid(uuids[i])
            for (var j = 0; j < part.length; ++j)
                merged.push(part[j])
        }
        averagePopup.previewRows = merged
        averagePopup.previewOverlayRows = uuids.length >= 2
                ? EisService.previewAverageDataSets(uuids) : []
        averagePopup.previewOverlayLegend = qsTr("平均")
    }

    EisDataSetProcessPopup {
        id: averagePopup
        popupParent: root.popupParent
        dialogTitle: qsTr("多数据集平均 (Average)")
        onOpened: {
            root.refreshAverageList()
        }

        sidebarContent: Component {
            ColumnLayout {
                width: parent.width
                spacing: 8
                TextField {
                    Layout.fillWidth: true
                    placeholderText: qsTr("筛选…")
                    text: root.averageFilterText
                    onTextChanged: {
                        root.averageFilterText = text
                        root.refreshAverageList()
                    }
                }
                ScrollView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    Column {
                        width: parent.width
                        spacing: 4
                        Repeater {
                            model: root.averageListModel
                            delegate: RowLayout {
                                width: parent.width
                                visible: modelData.compatible
                                CheckBox {
                                    checked: modelData.checked
                                    onToggled: {
                                        var copy = root.averageSelected
                                        if (checked)
                                            copy[modelData.uuid] = true
                                        else
                                            delete copy[modelData.uuid]
                                        root.averageSelected = copy
                                        root.refreshAverageList()
                                    }
                                }
                                Label {
                                    Layout.fillWidth: true
                                    text: modelData.label
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }
                Label { text: qsTr("标签"); font.pixelSize: 12; color: Theme.textSecondary }
                TextField {
                    Layout.fillWidth: true
                    text: root.averageLabelText
                    onTextChanged: root.averageLabelText = text
                }
            }
        }

        footerContent: Component {
            Item {
                implicitHeight: footerRow.implicitHeight + 24
                width: parent ? parent.width : 400
                RowLayout {
                    id: footerRow
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: 12
                    spacing: 8
                    Button {
                        text: qsTr("接受")
                        highlighted: true
                        onClicked: {
                            var uuids = []
                            for (var k in root.averageSelected) {
                                if (root.averageSelected[k])
                                    uuids.push(k)
                            }
                            if (uuids.length < 2)
                                return
                            if (EisService.averageDataSets(uuids, root.averageLabelText.trim()))
                                averagePopup.close()
                        }
                    }
                Button {
                    text: qsTr("全选")
                    onClicked: {
                        var copy = {}
                        for (var i = 0; i < root.averageListModel.length; ++i) {
                            var it = root.averageListModel[i]
                            if (it.compatible)
                                copy[it.uuid] = true
                        }
                        root.averageSelected = copy
                        root.refreshAverageList()
                    }
                }
                Button {
                    text: qsTr("全不选")
                    onClicked: {
                        root.averageSelected = {}
                        root.refreshAverageList()
                    }
                }
                CheckBox {
                    text: qsTr("导纳 Y")
                    checked: averagePopup.previewUseAdmittance
                    onToggled: averagePopup.previewUseAdmittance = checked
                }
                Item { Layout.fillWidth: true }
                Button { text: qsTr("取消"); onClicked: averagePopup.close() }
                }
            }
        }
    }

    property var interpolateRows: []
    property var interpolateSelected: ({})

    function refreshInterpolateTable() {
        interpolateRows = EisService.spectrumRowsForDataSetUuid(root.targetUuid)
        interpolateSelected = {}
        interpolatePopup.previewRows = interpolateRows
        interpolatePopup.previewOverlayRows = []
    }

    EisDataSetProcessPopup {
        id: interpolatePopup
        popupParent: root.popupParent
        dialogTitle: qsTr("插值 / 平滑数据点 (Interpolate)")
        onOpened: root.refreshInterpolateTable()

        sidebarContent: Component {
            ColumnLayout {
                width: parent.width
                spacing: 8
                RowLayout {
                    Layout.fillWidth: true
                    Label { text: qsTr("点数") }
                    SpinBox {
                        from: 2
                        to: 9999
                        value: root.interpolateNumPointsVal
                        onValueChanged: root.interpolateNumPointsVal = value
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Label { text: qsTr("迭代") }
                    SpinBox {
                        from: 1
                        to: 100
                        value: root.interpolateIterationsVal
                        onValueChanged: root.interpolateIterationsVal = value
                    }
                }
                CheckBox {
                    text: qsTr("极坐标 (Polar)")
                    checked: root.interpolatePolarVal
                    onToggled: root.interpolatePolarVal = checked
                }
                ScrollView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    Column {
                        width: parent.width
                        Repeater {
                            model: root.interpolateRows
                            delegate: RowLayout {
                                width: parent.width
                                property int pointIndex: index
                                CheckBox {
                                    checked: root.interpolateSelected[pointIndex] === true
                                    onToggled: {
                                        var copy = root.interpolateSelected
                                        if (checked)
                                            copy[pointIndex] = true
                                        else
                                            delete copy[pointIndex]
                                        root.interpolateSelected = copy
                                    }
                                }
                                Label { Layout.preferredWidth: 28; text: String(modelData.index) }
                                Label { Layout.fillWidth: true; text: Number(modelData.freq).toExponential(2); font.pixelSize: 11 }
                            }
                        }
                    }
                }
            }
        }

        footerContent: Component {
            Item {
                implicitHeight: interpolateFooter.implicitHeight + 24
                width: parent ? parent.width : 400
                RowLayout {
                    id: interpolateFooter
                    anchors.margins: 12
                    anchors.fill: parent
                    Button {
                        text: qsTr("接受")
                        highlighted: true
                        onClicked: {
                            var selected = []
                            for (var k in root.interpolateSelected) {
                                if (root.interpolateSelected[k])
                                    selected.push(Number(k))
                            }
                            var opts = {
                                numPoints: root.interpolateNumPointsVal,
                                numIterations: root.interpolateIterationsVal,
                                polar: root.interpolatePolarVal,
                                selectedIndices: selected
                            }
                            if (EisService.interpolateDataSet(root.targetUuid, opts))
                                interpolatePopup.close()
                        }
                    }
                    Item { Layout.fillWidth: true }
                    Button { text: qsTr("取消"); onClicked: interpolatePopup.close() }
                }
            }
        }
    }

    function parallelOptionsMap() {
        if (root.parallelModeIndex === 1)
            return { mode: "circuit", cdc: root.parallelCdcText.trim() }
        return {
            mode: "constant",
            constantRe: Number(root.parallelReText),
            constantNegIm: Number(root.parallelNegImText)
        }
    }

    function refreshParallelPreview() {
        parallelPopup.previewRows = EisService.spectrumRowsForDataSetUuid(root.targetUuid)
        parallelPopup.previewOverlayRows = EisService.previewParallelImpedance(
                    root.targetUuid, parallelOptionsMap())
        parallelPopup.previewOverlayLegend = qsTr("并联后")
    }

    EisDataSetProcessPopup {
        id: parallelPopup
        popupParent: root.popupParent
        dialogTitle: qsTr("添加并联阻抗 (Parallel)")
        onOpened: root.refreshParallelPreview()

        sidebarContent: Component {
            ColumnLayout {
                width: parent.width
                spacing: 8
                ComboBox {
                    Layout.fillWidth: true
                    model: [qsTr("常数"), qsTr("电路 (CDC)")]
                    currentIndex: root.parallelModeIndex
                    onCurrentIndexChanged: {
                        root.parallelModeIndex = currentIndex
                        root.refreshParallelPreview()
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    visible: root.parallelModeIndex === 0
                    Label { text: qsTr("Re(Z) =") }
                    TextField {
                        Layout.fillWidth: true
                        text: root.parallelReText
                        onTextChanged: root.parallelReText = text
                        onEditingFinished: root.refreshParallelPreview()
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    visible: root.parallelModeIndex === 0
                    Label { text: qsTr("-Im(Z) =") }
                    TextField {
                        Layout.fillWidth: true
                        text: root.parallelNegImText
                        onTextChanged: root.parallelNegImText = text
                        onEditingFinished: root.refreshParallelPreview()
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    visible: root.parallelModeIndex === 1
                    TextField {
                        Layout.fillWidth: true
                        text: root.parallelCdcText
                        onTextChanged: root.parallelCdcText = text
                        onEditingFinished: root.refreshParallelPreview()
                    }
                    Button {
                        text: qsTr("编辑")
                        enabled: EisService.cppCircuitEditorEnabled
                        onClicked: root.openCircuitEditorForCdc(root.parallelCdcText, function(cdc) {
                            root.parallelCdcText = cdc
                            root.refreshParallelPreview()
                        })
                    }
                }
            }
        }

        footerContent: Component {
            RowLayout {
                Layout.margins: 12
                Button {
                    text: qsTr("接受")
                    highlighted: true
                    onClicked: {
                        if (EisService.addParallelImpedanceToDataSet(root.targetUuid, root.parallelOptionsMap()))
                            parallelPopup.close()
                    }
                }
                Item { Layout.fillWidth: true }
                Button { text: qsTr("取消"); onClicked: parallelPopup.close() }
            }
        }
    }

    property var subtractFitModel: []
    property var subtractDataSetModel: []

    function refreshSubtractCombos() {
        subtractFitModel = EisService.fitResultsForDataSet(root.targetUuid)
        subtractDataSetModel = EisService.dataSetUuidsCompatibleWith(root.targetUuid)
    }

    function subtractOptionsMap() {
        if (root.subtractModeIndex === 0) {
            return {
                mode: "constant",
                constantRe: Number(root.subtractReText),
                constantNegIm: Number(root.subtractNegImText)
            }
        }
        if (root.subtractModeIndex === 1)
            return { mode: "circuit", cdc: root.subtractCdcText.trim() }
        if (root.subtractModeIndex === 2) {
            var fit = root.subtractFitModel[root.subtractFitIndex]
            return fit ? { mode: "fit", fitResult: fit.fit } : {}
        }
        var ds = root.subtractDataSetModel[root.subtractDataSetIndex]
        return ds ? { mode: "dataset", referenceUuid: ds.uuid } : {}
    }

    function refreshSubtractPreview() {
        subtractPopup.previewRows = EisService.spectrumRowsForDataSetUuid(root.targetUuid)
        var opts = subtractOptionsMap()
        subtractPopup.previewOverlayRows = Object.keys(opts).length > 0
                ? EisService.previewSubtractImpedance(root.targetUuid, opts) : []
        subtractPopup.previewOverlayLegend = qsTr("减去后")
    }

    EisDataSetProcessPopup {
        id: subtractPopup
        popupParent: root.popupParent
        dialogTitle: qsTr("减去阻抗 (Subtract)")
        onOpened: {
            root.refreshSubtractCombos()
            root.refreshSubtractPreview()
        }

        sidebarContent: Component {
            ColumnLayout {
                width: parent.width
                spacing: 8
                ComboBox {
                    Layout.fillWidth: true
                    model: [qsTr("常数"), qsTr("电路 (CDC)"), qsTr("拟合结果"), qsTr("数据集")]
                    currentIndex: root.subtractModeIndex
                    onCurrentIndexChanged: {
                        root.subtractModeIndex = currentIndex
                        root.refreshSubtractPreview()
                    }
                }
                RowLayout {
                    visible: root.subtractModeIndex === 0
                    Label { text: qsTr("Re(Z) =") }
                    TextField {
                        Layout.fillWidth: true
                        text: root.subtractReText
                        onTextChanged: root.subtractReText = text
                        onEditingFinished: root.refreshSubtractPreview()
                    }
                }
                RowLayout {
                    visible: root.subtractModeIndex === 0
                    Label { text: qsTr("-Im(Z) =") }
                    TextField {
                        Layout.fillWidth: true
                        text: root.subtractNegImText
                        onTextChanged: root.subtractNegImText = text
                        onEditingFinished: root.refreshSubtractPreview()
                    }
                }
                RowLayout {
                    visible: root.subtractModeIndex === 1
                    TextField {
                        Layout.fillWidth: true
                        text: root.subtractCdcText
                        onTextChanged: root.subtractCdcText = text
                        onEditingFinished: root.refreshSubtractPreview()
                    }
                    Button {
                        text: qsTr("编辑")
                        enabled: EisService.cppCircuitEditorEnabled
                        onClicked: root.openCircuitEditorForCdc(root.subtractCdcText, function(cdc) {
                            root.subtractCdcText = cdc
                            root.refreshSubtractPreview()
                        })
                    }
                }
                ComboBox {
                    Layout.fillWidth: true
                    visible: root.subtractModeIndex === 2
                    model: root.subtractFitModel
                    textRole: "cdc"
                    currentIndex: root.subtractFitIndex
                    onCurrentIndexChanged: {
                        root.subtractFitIndex = currentIndex
                        root.refreshSubtractPreview()
                    }
                }
                ComboBox {
                    Layout.fillWidth: true
                    visible: root.subtractModeIndex === 3
                    model: root.subtractDataSetModel
                    textRole: "label"
                    currentIndex: root.subtractDataSetIndex
                    onCurrentIndexChanged: {
                        root.subtractDataSetIndex = currentIndex
                        root.refreshSubtractPreview()
                    }
                }
            }
        }

        footerContent: Component {
            RowLayout {
                Layout.margins: 12
                Button {
                    text: qsTr("接受")
                    highlighted: true
                    onClicked: {
                        var opts = root.subtractOptionsMap()
                        if (Object.keys(opts).length === 0)
                            return
                        if (EisService.subtractImpedanceFromDataSet(root.targetUuid, opts))
                            subtractPopup.close()
                    }
                }
                Item { Layout.fillWidth: true }
                Button { text: qsTr("取消"); onClicked: subtractPopup.close() }
            }
        }
    }

    property var toggleRows: []

    function computeTogglePreviewMask() {
        if (toggleExcludeAllPreview) {
            var allExcluded = {}
            for (var e = 0; e < toggleRows.length; ++e)
                allExcluded[String(toggleRows[e].index)] = true
            return allExcluded
        }
        if (toggleIncludeAllPreview)
            return {}
        var lo = Math.min(toggleFromIndex, toggleToIndex)
        var hi = Math.max(toggleFromIndex, toggleToIndex)
        var out = {}
        for (var j = 0; j < toggleRows.length; ++j) {
            var row = toggleRows[j]
            var idx = String(row.index)
            var origHidden = toggleOriginalMask[idx] === true
            var hidden = (j >= lo && j <= hi) ? !origHidden : origHidden
            if (hidden)
                out[idx] = true
        }
        return out
    }

    function refreshToggleCombos() {
        toggleRows = EisService.spectrumRowsForDataSetUuid(root.targetUuid)
        var labels = []
        var orig = {}
        for (var i = 0; i < toggleRows.length; ++i) {
            labels.push(rowLabel(toggleRows[i]))
            if (toggleRows[i].hidden)
                orig[String(toggleRows[i].index)] = true
        }
        togglePointLabels = labels
        toggleOriginalMask = orig
        toggleExcludeAllPreview = false
        toggleIncludeAllPreview = false
        if (toggleRows.length > 0) {
            toggleFromIndex = 0
            toggleToIndex = toggleRows.length - 1
        } else {
            toggleFromIndex = 0
            toggleToIndex = 0
        }
    }

    function refreshTogglePreview() {
        var mask = computeTogglePreviewMask()
        var included = []
        var excluded = []
        for (var i = 0; i < toggleRows.length; ++i) {
            var src = toggleRows[i]
            var pt = {
                freq: src.freq,
                re: src.re,
                negIm: src.negIm,
                mod: src.mod,
                negPhase: src.negPhase,
                index: src.index,
                hidden: false
            }
            if (mask[String(src.index)] === true)
                excluded.push(pt)
            else
                included.push(pt)
        }
        togglePopup.previewRows = included
        togglePopup.previewOverlayRows = excluded
        togglePopup.previewOverlayLegend = qsTr("Excluded")
    }

    EisDataSetProcessPopup {
        id: togglePopup
        popupParent: root.popupParent
        plotDataSetMode: true
        dialogTitle: qsTr("切换数据点")
        onOpened: {
            root.refreshToggleCombos()
            root.refreshTogglePreview()
        }

        sidebarContent: Component {
            ColumnLayout {
                width: parent.width
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Label {
                        text: qsTr("从")
                        font.pixelSize: 12
                        Layout.preferredWidth: 28
                    }
                    ComboBox {
                        Layout.fillWidth: true
                        implicitHeight: root.processComboHeight
                        topPadding: 0
                        bottomPadding: 0
                        model: root.togglePointLabels.slice(0, Math.max(0, root.toggleToIndex))
                        currentIndex: root.toggleFromIndex
                        popup.height: Math.min(240, Math.max(1, count) * 28)
                        delegate: ItemDelegate {
                            width: parent.width
                            implicitHeight: 28
                            contentItem: Label {
                                text: modelData
                                elide: Text.ElideRight
                                font.pixelSize: 11
                                leftPadding: 8
                            }
                        }
                        onActivated: {
                            root.toggleFromIndex = currentIndex
                            root.toggleExcludeAllPreview = false
                            root.toggleIncludeAllPreview = false
                            root.refreshTogglePreview()
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Label {
                        text: qsTr("到")
                        font.pixelSize: 12
                        Layout.preferredWidth: 28
                    }
                    ComboBox {
                        id: toggleToCombo
                        Layout.fillWidth: true
                        implicitHeight: root.processComboHeight
                        topPadding: 0
                        bottomPadding: 0
                        model: root.togglePointLabels.slice(root.toggleFromIndex + 1)
                        currentIndex: Math.max(0, root.toggleToIndex - root.toggleFromIndex - 1)
                        popup.height: Math.min(240, Math.max(1, count) * 28)
                        delegate: ItemDelegate {
                            width: parent.width
                            implicitHeight: 28
                            contentItem: Label {
                                text: modelData
                                elide: Text.ElideRight
                                font.pixelSize: 11
                                leftPadding: 8
                            }
                        }
                        onActivated: {
                            root.toggleToIndex = root.toggleFromIndex + 1 + currentIndex
                            root.toggleExcludeAllPreview = false
                            root.toggleIncludeAllPreview = false
                            root.refreshTogglePreview()
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Button {
                        text: qsTr("全部排除")
                        onClicked: {
                            root.toggleExcludeAllPreview = true
                            root.toggleIncludeAllPreview = false
                            root.refreshTogglePreview()
                        }
                    }
                    Button {
                        text: qsTr("全部包含")
                        onClicked: {
                            root.toggleIncludeAllPreview = true
                            root.toggleExcludeAllPreview = false
                            root.refreshTogglePreview()
                        }
                    }
                }

                Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    font.pixelSize: 11
                    color: Theme.textSecondary
                    text: qsTr("选择索引范围后点「接受」，将翻转该范围内各点的 Mask 状态。")
                }
            }
        }

        footerContent: Component {
            Item {
                implicitHeight: toggleFooter.implicitHeight + 24
                width: parent ? parent.width : 400
                RowLayout {
                    id: toggleFooter
                    anchors.margins: 12
                    anchors.fill: parent
                    Button {
                        text: qsTr("接受")
                        highlighted: true
                        onClicked: {
                            var mask = root.computeTogglePreviewMask()
                            if (EisService.applyDataSetMaskForUuid(root.targetUuid, mask))
                                togglePopup.close()
                        }
                    }
                    CheckBox {
                        text: qsTr("导纳 Y")
                        checked: togglePopup.previewUseAdmittance
                        onToggled: togglePopup.previewUseAdmittance = checked
                    }
                    Item { Layout.fillWidth: true }
                    Button { text: qsTr("取消"); onClicked: togglePopup.close() }
                }
            }
        }
    }

    property var copyMaskSources: []

    function refreshCopyMaskSources() {
        copyMaskSources = []
        for (var i = 0; i < dataSetSummaries.length; ++i) {
            var d = dataSetSummaries[i]
            if (!d || d.uuid === root.targetUuid)
                continue
            copyMaskSources.push({ uuid: d.uuid, label: d.label || d.name || "" })
        }
        copyMaskSourceIndex = copyMaskSources.length > 0 ? 0 : -1
    }

    function refreshCopyMaskPreview() {
        copyMaskPopup.previewRows = EisService.spectrumRowsForDataSetUuid(root.targetUuid)
        copyMaskPopup.previewOverlayRows = []
    }

    EisDataSetProcessPopup {
        id: copyMaskPopup
        popupParent: root.popupParent
        dialogTitle: qsTr("复制掩码 (Copy mask)")
        onOpened: root.refreshCopyMaskPreview()

        sidebarContent: Component {
            ColumnLayout {
                width: parent.width
                spacing: 8
                Label { text: qsTr("来源数据集") }
                ComboBox {
                    Layout.fillWidth: true
                    model: root.copyMaskSources
                    textRole: "label"
                    currentIndex: root.copyMaskSourceIndex
                    onCurrentIndexChanged: root.copyMaskSourceIndex = currentIndex
                }
            }
        }

        footerContent: Component {
            Item {
                implicitHeight: copyFooter.implicitHeight + 24
                width: parent ? parent.width : 400
                RowLayout {
                    id: copyFooter
                    anchors.margins: 12
                    anchors.fill: parent
                    Button {
                        text: qsTr("接受")
                        highlighted: true
                        onClicked: {
                            var src = root.copyMaskSources[root.copyMaskSourceIndex]
                            if (!src)
                                return
                            if (EisService.copyDataSetMaskFrom(root.targetUuid, src.uuid))
                                copyMaskPopup.close()
                        }
                    }
                    Item { Layout.fillWidth: true }
                    Button { text: qsTr("取消"); onClicked: copyMaskPopup.close() }
                }
            }
        }
    }

    EisCircuitEditorDialog {
        id: processCircuitEditor
        property var acceptCallback: null
        property string resultCdc: ""
        parent: root.popupParent
        onAccepted: function(cdc) {
            resultCdc = cdc
            if (acceptCallback)
                acceptCallback(cdc)
        }
    }

    function openCircuitEditorForCdc(initialCdc, callback) {
        if (!EisService.cppCircuitEditorEnabled)
            return
        var cdc = initialCdc || "R"
        var rows = EisService.spectrumRowsForDataSetUuid(root.targetUuid)
        EisService.prepareCircuitEditor(cdc, rows, 10)
        processCircuitEditor.initialCdc = cdc
        processCircuitEditor.hasExperimentalData = rows.length > 0
        processCircuitEditor.previewDataRows = rows
        processCircuitEditor.acceptCallback = callback
        processCircuitEditor.open()
    }
}
