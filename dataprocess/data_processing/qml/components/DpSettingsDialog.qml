import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.DataProcessing 1.0

Popup {
    id: root
    modal: true
    focus: true
    width: DpMetrics.dialogWidth
    height: Math.min(DpMetrics.dialogMaxHeight,
                     parent ? parent.height - DpMetrics.dialogVerticalMargin : DpMetrics.dialogMaxHeight)
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    signal processingRequested(var step)
    signal overlayRequested(string fileId)
    signal parallelRequested(var fileIds)
    signal pagePatchRequested(var patch)
    signal manualResultRequested(var row)
    signal peakRequested(var peakDef)
    signal messageRequested(string message)

    property string dialogId: ""
    property var page: null
    property var dataset: null
    property string currentFileId: ""
    property int smoothWindow: 5
    property string semiMode: "integral"
    property string selectedOverlayFile: ""
    property var parallelSelection: []
    property string manualLabel: ""
    property string manualValue: ""
    property real rangeMin: dataset && dataset.points.length ? dataset.points[0].x : 0
    property real rangeMax: dataset && dataset.points.length ? dataset.points[dataset.points.length - 1].x : 1
    property string saveName: page ? page.title + "_processed" : "processed"
    property string exportFormat: "png"

    function titleForDialog() {
        var titles = {
            "overlay-stack": "增加层叠文件", "overlay-parallel": "增加平行文件",
            "manual": "手动结果", "peak": "峰型定义", "options": "图形选项",
            "bg": "背景颜色", "font": "字体", "smooth": "平滑",
            "derivative": "求导", "integral": "积分", "semi": "半积分 / 半求导",
            "baseline": "基线修正", "save": "保存数据", "export": "导出图形"
        }
        return titles[dialogId] || "设置"
    }

    function otherFiles() {
        var all = DataProcessingService.allFiles()
        var out = []
        for (var i = 0; i < all.length; ++i) {
            if (all[i].id !== currentFileId)
                out.push(all[i])
        }
        return out
    }

    function isParallelSelected(fileId) {
        return parallelSelection.indexOf(fileId) >= 0
    }

    function toggleParallel(fileId) {
        var next = parallelSelection.slice()
        var idx = next.indexOf(fileId)
        if (idx >= 0)
            next.splice(idx, 1)
        else if (next.length < 8)
            next.push(fileId)
        parallelSelection = next
    }

    function apply() {
        if (dialogId === "smooth")
            processingRequested({ type: "smooth", label: "平滑·移动平均", window: smoothWindow })
        else if (dialogId === "derivative")
            processingRequested({ type: "derivative", label: "一阶求导" })
        else if (dialogId === "integral")
            processingRequested({ type: "integral", label: "数值积分" })
        else if (dialogId === "semi")
            processingRequested({ type: "semi", label: semiMode === "integral" ? "半积分" : "半求导", mode: semiMode })
        else if (dialogId === "baseline")
            processingRequested({ type: "baseline", label: "基线修正·线性" })
        else if (dialogId === "overlay-stack" && selectedOverlayFile.length > 0)
            overlayRequested(selectedOverlayFile)
        else if (dialogId === "overlay-parallel")
            parallelRequested(parallelSelection)
        else if (dialogId === "manual" && manualLabel.trim().length > 0)
            manualResultRequested({ label: manualLabel.trim(), value: manualValue.trim().length ? manualValue.trim() : "—" })
        else if (dialogId === "peak")
            peakRequested({ type: "高斯型", rangeMin: Number(rangeMin), rangeMax: Number(rangeMax) })
        else if (dialogId === "save")
            messageRequested("已保存处理后数据：" + (saveName.trim().length ? saveName.trim() : "processed"))
        else if (dialogId === "export")
            messageRequested("已导出图形：" + (page ? page.title : "graph") + "." + exportFormat)
        else
            close()
        close()
    }

    background: Rectangle {
        radius: DpMetrics.radiusXl
        color: DpTheme.card
        border.color: DpTheme.border
        border.width: DpMetrics.borderWidth
    }

    contentItem: ColumnLayout {
        spacing: DpMetrics.spacingNone

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: DpMetrics.dialogHeaderHeight
            Layout.leftMargin: DpMetrics.formSideMargin
            Layout.rightMargin: DpMetrics.spacingXl

            Label {
                Layout.fillWidth: true
                text: root.titleForDialog()
                color: DpTheme.text
                font.pixelSize: DpTypography.sectionTitle
                font.weight: Font.Medium
            }
            Button {
                text: "×"
                flat: true
                onClicked: root.close()
            }
        }

        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: DpMetrics.dividerSize; color: DpTheme.border }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: width
            contentHeight: formColumn.implicitHeight + DpMetrics.formBottomPad
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            Column {
                id: formColumn
                width: parent.width - DpMetrics.formSideMargin * 2
                x: DpMetrics.formSideMargin
                y: DpMetrics.formTopMargin
                spacing: DpMetrics.formFieldSpacing

                DpDialogField {
                    visible: root.dialogId === "smooth"
                    label: qsTr("窗口点数：") + root.smoothWindow
                    Slider {
                        from: 3
                        to: 25
                        stepSize: 2
                        value: root.smoothWindow
                        onMoved: root.smoothWindow = value
                    }
                }

                Label {
                    visible: root.dialogId === "derivative"
                    text: qsTr("对当前曲线计算一阶导数 dy/dx，用于识别拐点与峰位。")
                    wrapMode: Text.WordWrap
                    color: DpTheme.textMuted
                    font.pixelSize: DpTypography.body
                }

                Label {
                    visible: root.dialogId === "integral"
                    text: qsTr("对当前曲线做数值积分（梯形法），用于求电荷量 / 峰面积。")
                    wrapMode: Text.WordWrap
                    color: DpTheme.textMuted
                    font.pixelSize: DpTypography.body
                }

                DpDialogField {
                    visible: root.dialogId === "semi"
                    label: qsTr("运算类型")
                    ComboBox {
                        model: [qsTr("半积分 (m = −1/2)"), qsTr("半求导 (m = +1/2)")]
                        onCurrentIndexChanged: root.semiMode = currentIndex === 0 ? "integral" : "derivative"
                    }
                }

                Label {
                    visible: root.dialogId === "baseline"
                    text: qsTr("基线方法：线性基线。按首尾点拟合基线并扣除。")
                    wrapMode: Text.WordWrap
                    color: DpTheme.textMuted
                    font.pixelSize: DpTypography.body
                }

                DpDialogField {
                    visible: root.dialogId === "peak"
                    label: qsTr("峰（波）搜索范围")
                    RowLayout {
                        TextField { text: String(root.rangeMin); onEditingFinished: root.rangeMin = Number(text); Layout.fillWidth: true }
                        Label { text: "~"; color: DpTheme.textMuted }
                        TextField { text: String(root.rangeMax); onEditingFinished: root.rangeMax = Number(text); Layout.fillWidth: true }
                    }
                }

                DpDialogField {
                    visible: root.dialogId === "overlay-stack"
                    label: qsTr("选择要层叠叠加的数据文件")
                    DpFileChoiceList {
                        files: root.otherFiles()
                        selectedFile: root.selectedOverlayFile
                        onFileClicked: function(fileId) { root.selectedOverlayFile = fileId }
                    }
                }

                DpDialogField {
                    visible: root.dialogId === "overlay-parallel"
                    label: qsTr("选择平行文件（已选 ") + root.parallelSelection.length + " / 8）"
                    DpFileChoiceList {
                        files: root.otherFiles()
                        multiSelect: true
                        selectedFiles: root.parallelSelection
                        onFileClicked: function(fileId) { root.toggleParallel(fileId) }
                    }
                }

                DpDialogField {
                    visible: root.dialogId === "manual"
                    label: qsTr("结果名称")
                    TextField { text: root.manualLabel; placeholderText: qsTr("如：自定义峰电流"); onTextChanged: root.manualLabel = text }
                }
                DpDialogField {
                    visible: root.dialogId === "manual"
                    label: qsTr("结果数值")
                    TextField { text: root.manualValue; placeholderText: qsTr("如：42.6 μA"); onTextChanged: root.manualValue = text }
                }

                DpDialogField {
                    visible: root.dialogId === "options"
                    label: qsTr("图形显示")
                    Column {
                        spacing: DpMetrics.spacingSm
                        CheckBox { text: qsTr("显示网格"); checked: root.page && root.page.options.grid; onToggled: root.pagePatchRequested({ options: { grid: checked, markers: root.page.options.markers, legend: root.page.options.legend, lineWidth: root.page.options.lineWidth } }) }
                        CheckBox { text: qsTr("显示数据点标记"); checked: root.page && root.page.options.markers; onToggled: root.pagePatchRequested({ options: { grid: root.page.options.grid, markers: checked, legend: root.page.options.legend, lineWidth: root.page.options.lineWidth } }) }
                        CheckBox { text: qsTr("显示图例"); checked: root.page && root.page.options.legend; onToggled: root.pagePatchRequested({ options: { grid: root.page.options.grid, markers: root.page.options.markers, legend: checked, lineWidth: root.page.options.lineWidth } }) }
                    }
                }

                DpDialogField {
                    visible: root.dialogId === "bg"
                    label: qsTr("画布背景")
                    RowLayout {
                        Button { text: qsTr("默认"); onClicked: root.pagePatchRequested({ bg: "card" }) }
                        Button { text: qsTr("白底"); onClicked: root.pagePatchRequested({ bg: "white" }) }
                        Button { text: qsTr("黑底"); onClicked: root.pagePatchRequested({ bg: "black" }) }
                    }
                }

                DpDialogField {
                    visible: root.dialogId === "font"
                    label: qsTr("坐标 / 标注字体：") + (root.page ? root.page.fontSize : DpTypography.defaultPlotFont) + " px"
                    Slider {
                        from: DpTypography.minPlotFont
                        to: DpTypography.maxPlotFont
                        stepSize: 1
                        value: root.page ? root.page.fontSize : DpTypography.defaultPlotFont
                        onMoved: root.pagePatchRequested({ fontSize: value })
                    }
                }

                DpDialogField {
                    visible: root.dialogId === "save"
                    label: qsTr("文件名")
                    TextField { text: root.saveName; onTextChanged: root.saveName = text }
                }
                DpDialogField {
                    visible: root.dialogId === "export"
                    label: qsTr("图片格式")
                    ComboBox {
                        model: ["png", "jpg", "svg", "pdf"]
                        onCurrentTextChanged: root.exportFormat = currentText
                    }
                }
            }
        }

        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: DpMetrics.dividerSize; color: DpTheme.border }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: DpMetrics.dialogFooterHeight
            Layout.leftMargin: DpMetrics.formSideMargin
            Layout.rightMargin: DpMetrics.formSideMargin
            Item { Layout.fillWidth: true }
            Button { text: qsTr("取消"); onClicked: root.close() }
            Button {
                text: root.dialogId === "save" ? qsTr("保存") : root.dialogId === "export" ? qsTr("导出") : qsTr("应用")
                highlighted: true
                onClicked: root.apply()
            }
        }
    }
}
