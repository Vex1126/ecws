import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import qtbase
import ec.EIS 1.0

/**
 * DearEIS DataSetsTab (deareis.gui.data_sets):
 * - Load → SELECT_DATA_SET_FILES → program load_data_set_files → SELECT_DATA_SET
 * - Plots: Nyquist, Bode, Real & imag.
 */
Item {
    id: root

    property var theme: null
    property var rows: []
    property var dataSetSummaries: []
    property string activeDataSetUuid: ""
    property bool busy: false
    property string loadStatusMessage: ""
    /** When fitting/simulation tab is active, skip dataset Canvas paint (primary-host stack). */
    property bool plotSuspended: false

    readonly property var currentDataSet: {
        if (activeDatasetIndex < 0 || activeDatasetIndex >= dataSetSummaries.length)
            return null
        return dataSetSummaries[activeDatasetIndex]
    }

    signal loadRequested(var paths)
    signal deleteRequested(string uuid)
    signal dataSetSelected(string uuid)
    signal labelEdited(string uuid, string label)
    signal pointMaskToggled(int index, bool hidden)
    signal processAverageRequested()
    signal processInterpolateRequested()
    signal processParallelRequested()
    signal processSubtractRequested()
    signal togglePointsRequested()
    signal copyMaskRequested()

    property int activeDatasetIndex: {
        for (var i = 0; i < dataSetSummaries.length; ++i) {
            if (dataSetSummaries[i].uuid === activeDataSetUuid)
                return i
        }
        return dataSetSummaries.length > 0 ? 0 : -1
    }

    property string datasetLabel: {
        if (!currentDataSet)
            return ""
        return currentDataSet.label || currentDataSet.name || ""
    }

    property string datasetPath: {
        if (!currentDataSet)
            return ""
        return String(currentDataSet.path || currentDataSet.filePath || "")
    }

    property var dataSetComboModel: []
    property int dataSetComboIndex: 0
    property bool _refreshingCombos: false

    function refreshComboModel() {
        _refreshingCombos = true
        var labels = []
        for (var i = 0; i < dataSetSummaries.length; ++i) {
            var d = dataSetSummaries[i]
            labels.push((d && (d.label || d.name)) ? (d.label || d.name) : "")
        }
        dataSetComboModel = labels
        var idx = root.activeDatasetIndex
        dataSetComboIndex = idx >= 0 ? idx : 0
        _refreshingCombos = false
    }

    /** Qt6 FileDialog.selectedFiles 可能是 url 对象或 file:/// 字符串 */
    function localPathFromPickerEntry(entry) {
        if (entry === undefined || entry === null)
            return ""
        if (typeof entry === "string") {
            if (entry.indexOf("file:") === 0)
                return decodeURIComponent(entry.replace(/^file:\/\/\//, "").replace(/^file:\/\//, ""))
            return entry
        }
        if (typeof entry.toLocalFile === "function")
            return entry.toLocalFile()
        var s = entry.toString ? entry.toString() : String(entry)
        if (s.indexOf("file:") === 0)
            return decodeURIComponent(s.replace(/^file:\/\/\//, "").replace(/^file:\/\//, ""))
        return s
    }

    readonly property int formControlHeight: 30
    readonly property int actionButtonWidth: 50

    FileDialog {
        id: loadDataDialog
        title: qsTr("选择数据文件")
        fileMode: FileDialog.OpenFiles
        nameFilters: [
            qsTr("所有支持的格式 (*)"),
            qsTr("CSV / 文本 (*.csv *.txt *.tsv *.dat)"),
            qsTr("BioLogic (*.mpt)"),
            qsTr("Gamry (*.dta)"),
            qsTr("ZView (*.z)"),
            qsTr("Ivium 数据 (*.idf *.ids)"),
            qsTr("JSON 文件 (*.json)")
        ]
        onAccepted: {
            var paths = []
            for (var i = 0; i < selectedFiles.length; ++i) {
                var localPath = root.localPathFromPickerEntry(selectedFiles[i])
                if (localPath.length > 0)
                    paths.push(localPath)
            }
            if (paths.length === 0)
                return
            root.loadStatusMessage = ""
            Qt.callLater(function() {
                root.loadRequested(paths)
            })
        }
    }

    onDataSetSummariesChanged: refreshComboModel()
    onActiveDataSetUuidChanged: refreshComboModel()

    Component.onCompleted: refreshComboModel()

    Rectangle {
        anchors.fill: parent
        color: Theme.inesaHomeContentBg

        ColumnLayout {
            anchors.fill: parent
            spacing: 8

            SplitView {
                id: datasetSplit
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.leftMargin: 20
                Layout.rightMargin: 20
                Layout.topMargin: 20
                orientation: Qt.Horizontal

            handle: Rectangle {
                implicitWidth: 8
                color: "transparent"

                HoverHandler {
                    id: splitHandleHover
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: 1
                    height: Math.max(0, parent.height - 48)
                    color: splitHandleHover.hovered ? Theme.inesaPrimaryBlue : "#DCE3EB"
                }
            }

            Rectangle {
                id: leftPanel
                SplitView.minimumWidth: 400
                SplitView.preferredWidth: 600
                SplitView.fillHeight: true
                radius: Theme.radiusMedium
                color: "#FFFFFF"
                border.color: "#DCE3EB"
                border.width: 1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 12

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: root.loadStatusMessage.length > 0 ? 148 : 136
                        radius: Theme.radiusSmall
                        color: "#F8FAFD"
                        border.color: "#E2E8F0"
                        border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 12

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 10

                                    GridLayout {
                                        Layout.fillWidth: true
                                        columns: 2
                                        columnSpacing: 10
                                        rowSpacing: 10

                                        Label {
                                            text: qsTr("数据集")
                                            color: Theme.textSecondary
                                            font.pixelSize: 12
                                            HoverHandler { id: dsLabelHover }
                                            ToolTip.visible: dsLabelHover.hovered
                                            ToolTip.delay: 300
                                            ToolTip.text: qsTr("当前可用的数据集列表，切换后表格、图表与后续拟合/仿真均使用此数据集。")
                                        }
                                        ComboBox {
                                            Layout.fillWidth: true
                                            implicitHeight: root.formControlHeight
                                            topPadding: 0
                                            bottomPadding: 0
                                            model: root.dataSetComboModel
                                            currentIndex: root.dataSetComboIndex
                                            onActivated: {
                                                if (root._refreshingCombos)
                                                    return
                                                root.dataSetComboIndex = currentIndex
                                                if (currentIndex >= 0 && currentIndex < root.dataSetSummaries.length)
                                                    root.dataSetSelected(root.dataSetSummaries[currentIndex].uuid)
                                            }
                                        }

                                        Label {
                                            text: qsTr("标签")
                                            color: Theme.textSecondary
                                            font.pixelSize: 12
                                            HoverHandler { id: labelLabelHover }
                                            ToolTip.visible: labelLabelHover.hovered
                                            ToolTip.delay: 300
                                            ToolTip.text: qsTr("数据集的显示名称，仅影响界面展示，不影响文件或拟合结果。")
                                        }
                                        TextField {
                                            id: labelField
                                            Layout.fillWidth: true
                                            implicitHeight: root.formControlHeight
                                            text: root.datasetLabel
                                            color: Theme.textPrimary
                                            placeholderTextColor: Theme.textDisabled
                                            background: Rectangle {
                                                radius: 4
                                                color: "#FFFFFF"
                                                border.color: "#D1D9E5"
                                            }
                                            onEditingFinished: {
                                                if (root.activeDataSetUuid.length > 0)
                                                    root.labelEdited(root.activeDataSetUuid, text)
                                            }
                                        }

                                        Label {
                                            text: qsTr("路径")
                                            color: Theme.textSecondary
                                            font.pixelSize: 12
                                            HoverHandler { id: pathLabelHover }
                                            ToolTip.visible: pathLabelHover.hovered
                                            ToolTip.delay: 300
                                            ToolTip.text: qsTr("数据集文件的来源路径，只读字段。")
                                        }
                                        TextField {
                                            Layout.fillWidth: true
                                            implicitHeight: root.formControlHeight
                                            readOnly: true
                                            text: root.datasetPath
                                            color: Theme.textPrimary
                                            placeholderText: qsTr("未设置")
                                            placeholderTextColor: Theme.textDisabled
                                            background: Rectangle {
                                                radius: 4
                                                color: "#FFFFFF"
                                                border.color: "#D1D9E5"
                                            }
                                        }
                                    }
                                }

                                ColumnLayout {
                                    Layout.preferredWidth: root.actionButtonWidth
                                    Layout.fillHeight: true
                                    spacing: 8

                                    Button {
                                        Layout.preferredWidth: root.actionButtonWidth
                                        text: qsTr("加载")
                                        implicitHeight: root.formControlHeight
                                        enabled: !root.busy
                                        HoverHandler { id: loadBtnHover }
                                        ToolTip.visible: loadBtnHover.hovered
                                        ToolTip.delay: 400
                                        ToolTip.text: qsTr("选择一个或多个数据文件（CSV、JSON、Ivium、BioLogic、Gamry 等）导入为数据集。")
                                        onClicked: loadDataDialog.open()
                                    }
                                    Button {
                                        Layout.preferredWidth: root.actionButtonWidth
                                        text: qsTr("删除")
                                        implicitHeight: root.formControlHeight
                                        enabled: root.activeDataSetUuid.length > 0 && !root.busy
                                        HoverHandler { id: deleteBtnHover }
                                        ToolTip.visible: deleteBtnHover.hovered
                                        ToolTip.delay: 400
                                        ToolTip.text: qsTr("删除当前选中的数据集（不会删除原始文件）。")
                                        onClicked: root.deleteRequested(root.activeDataSetUuid)
                                    }
                                    Button {
                                        id: processButton
                                        Layout.preferredWidth: root.actionButtonWidth
                                        text: qsTr("处理")
                                        implicitHeight: root.formControlHeight
                                        enabled: root.activeDataSetUuid.length > 0 && !root.busy
                                               && root.dataSetSummaries.length > 0
                                        HoverHandler { id: processBtnHover }
                                        ToolTip.visible: processBtnHover.hovered
                                        ToolTip.delay: 400
                                        ToolTip.text: qsTr("预处理：平均、插值、并联、减去、切换数据点、复制掩码。")
                                        onClicked: processMenu.open(processButton)
                                    }

                                    Menu {
                                        id: processMenu
                                        MenuItem {
                                            text: qsTr("平均…")
                                            enabled: root.dataSetSummaries.length >= 2
                                            onTriggered: root.processAverageRequested()
                                        }
                                        MenuItem {
                                            text: qsTr("插值…")
                                            enabled: root.activeDataSetUuid.length > 0
                                            onTriggered: root.processInterpolateRequested()
                                        }
                                        MenuItem {
                                            text: qsTr("并联…")
                                            enabled: root.activeDataSetUuid.length > 0
                                            onTriggered: root.processParallelRequested()
                                        }
                                        MenuItem {
                                            text: qsTr("减去…")
                                            enabled: root.activeDataSetUuid.length > 0
                                            onTriggered: root.processSubtractRequested()
                                        }
                                        MenuSeparator {}
                                        MenuItem {
                                            text: qsTr("切换数据点…")
                                            enabled: root.activeDataSetUuid.length > 0
                                            onTriggered: root.togglePointsRequested()
                                        }
                                        MenuItem {
                                            text: qsTr("复制掩码…")
                                            enabled: root.activeDataSetUuid.length > 0
                                                    && root.dataSetSummaries.length > 1
                                            onTriggered: root.copyMaskRequested()
                                        }
                                    }
                                    Item { Layout.fillHeight: true }
                                }
                            }

                            Label {
                                Layout.fillWidth: true
                                visible: root.loadStatusMessage.length > 0
                                text: root.loadStatusMessage
                                wrapMode: Text.WordWrap
                                color: "#B45309"
                                font.pixelSize: 11
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Theme.radiusSmall
                        color: "#FFFFFF"
                        border.color: "#E2E8F0"
                        border.width: 1

                        EisSpectrumTable {
                            anchors.fill: parent
                            theme: root.theme
                            rows: root.rows
                            onPointMaskToggled: function(index, hidden) {
                                root.pointMaskToggled(index, hidden)
                            }
                        }
                    }
                }
            }

            Rectangle {
                SplitView.minimumWidth: 320
                SplitView.fillWidth: true
                SplitView.fillHeight: true
                radius: Theme.radiusMedium
                color: "#FFFFFF"
                border.color: "#DCE3EB"
                border.width: 1

                EisPlotPanel {
                    id: dataPlotPanel
                    anchors.fill: parent
                    anchors.margins: 12
                    theme: root.theme
                    rows: root.rows
                    suspendPaint: root.plotSuspended
                    dataSetMode: true
                    showFrequency: true
                    includeResidualsTab: false
                    emptyPlotMessage: qsTr("请加载或选择数据集以显示图表")
                }
            }
        }

        EisHowToUseFooter {
            Layout.fillWidth: true
            Layout.leftMargin: 20
            Layout.rightMargin: 20
            Layout.bottomMargin: 12
            title: qsTr("如何使用：数据集")
            bullets: [
                qsTr("点击「加载」选择 CSV、JSON、Ivium (.idf/.ids)、BioLogic (.mpt)、Gamry (.dta) 等数据文件；加载后左侧表格列出每个频率点。"),
                qsTr("在「数据集」下拉中切换不同数据集，「标签」可编辑显示名，「路径」显示文件来源。"),
                qsTr("「Mask」列勾选某个点后，该点会从右侧 Nyquist / Bode / 实部&虚部 图中消失，也会排除出后续拟合与检验。"),
                qsTr("「处理」→「切换数据点」可批量翻转某段索引范围内各点的掩码；「复制掩码」可从其他数据集复制掩码。"),
                qsTr("鼠标悬停在 Nyquist 图上时，可显示最近数据点的频率值（需勾选「显示频率」）。")
            ]
        }
        }
    }
}
