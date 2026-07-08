import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.EIS 1.0

Item {
    id: contentRoot
    required property var host

    property alias cdcText: cdcField.text
    property alias maxFreqText: maxFreqField.text
    property alias minFreqText: minFreqField.text
    property alias pointsPerDecadeText: pointsPerDecadeField.text

    component LightField: TextField {
        Layout.fillWidth: true
        implicitHeight: host.formControlHeight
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

        readonly property int bodyHeight: cardBody.implicitHeight + 24
        implicitHeight: panelHeight > 0 ? panelHeight : bodyHeight
        Layout.preferredHeight: implicitHeight
        Layout.minimumHeight: implicitHeight

        radius: Theme.radiusSmall
        color: "#F8FAFD"
        border.color: "#E2E8F0"
        border.width: 1

        ColumnLayout {
            id: cardBody
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12
            width: parent.width - 24
            anchors.bottom: card.panelHeight > 0 ? parent.bottom : undefined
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

        ColumnLayout {
            anchors.fill: parent
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.leftMargin: 20
                Layout.rightMargin: 20
                Layout.topMargin: 20
                spacing: 20

            Rectangle {
                Layout.preferredWidth: host.sidebarWidth
                Layout.minimumWidth: 360
                Layout.fillHeight: true
                radius: Theme.radiusMedium
                color: "#FFFFFF"
                border.color: "#DCE3EB"
                border.width: 1

                Flickable {
                    id: simSidebarFlick
                    anchors.fill: parent
                    anchors.margins: 12
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    flickableDirection: Flickable.VerticalFlick
                    contentWidth: width
                    contentHeight: simSidebarColumn.implicitHeight + 20

                    ScrollBar.vertical: ScrollBar {
                        policy: simSidebarFlick.contentHeight > simSidebarFlick.height
                                ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
                    }

                    ColumnLayout {
                        id: simSidebarColumn
                        width: simSidebarFlick.width
                        spacing: 12

                        SectionCard {
                            title: qsTr("仿真设置")
                            panelHeight: host.simSettingsPanelHeight

                            GridLayout {
                                columns: 2
                                columnSpacing: 10
                                rowSpacing: 10
                                Layout.fillWidth: true

                                Label {
                                    text: qsTr("电路")
                                    color: Theme.textSecondary
                                    font.pixelSize: 12
                                    HoverHandler { id: simCdcLabelHover }
                                    ToolTip.visible: simCdcLabelHover.hovered
                                    ToolTip.delay: 300
                                    ToolTip.text: qsTr("待仿真的等效电路，使用 CDC 语法（如 R(RQ)(RQ)），或点「编辑」打开电路编辑器。")
                                }
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8
                                    LightField {
                                        id: cdcField
                                        Layout.fillWidth: true
                                        placeholderText: qsTr("例如 R(RQ)(RQ)")
                                        HoverHandler { id: simCdcFieldHover }
                                        ToolTip.visible: simCdcFieldHover.hovered
                                        ToolTip.delay: 600
                                        ToolTip.text: qsTr("CDC 电路描述语法：R=电阻，C=电容，L=电感，Q=常相位元件，[ ] 为串联，( ) 为并联。")
                                        onTextChanged: {
                                            if (host._syncingSettingsFields || text === host.simulationSettings.cdc)
                                                return
                                            host.simulationSettings = Object.assign({}, host.simulationSettings, {
                                                cdc: text,
                                                basic_cdc: text
                                            })
                                            host.circuitPreviewCdcText = text
                                            if (text.length > 0)
                                                EisService.scheduleCircuitPreviewLayout(text)
                                            host.persistSimulationSettings()
                                        }
                                    }
                                    Button {
                                        text: qsTr("编辑")
                                        implicitHeight: host.formControlHeight
                                        leftPadding: 6
                                        rightPadding: 6
                                        Layout.preferredWidth: host.cdcEditButtonWidth
                                        visible: EisService.cppCircuitEditorEnabled
                                        enabled: EisService.cppCircuitEditorEnabled
                                        ToolTip.visible: hovered
                                        ToolTip.text: qsTr("打开电路编辑器")
                                        onClicked: host.showCircuitEditor()
                                    }
                                }

                                Label {
                                    text: qsTr("最高频率 (Hz)")
                                    color: Theme.textSecondary
                                    font.pixelSize: 12
                                    HoverHandler { id: simMaxFreqLabelHover }
                                    ToolTip.visible: simMaxFreqLabelHover.hovered
                                    ToolTip.delay: 300
                                    ToolTip.text: qsTr("仿真频率范围的最大值（Hz），需大于最低频率。")
                                }
                                LightField {
                                    id: maxFreqField
                                    inputMethodHints: Qt.ImhFormattedNumbersOnly
                                    HoverHandler { id: simMaxFreqFieldHover }
                                    ToolTip.visible: simMaxFreqFieldHover.hovered
                                    ToolTip.delay: 600
                                    ToolTip.text: qsTr("例如 100000 表示最高 100 kHz。")
                                    onTextChanged: {
                                        if (host._syncingSettingsFields)
                                            return
                                        var v = parseFloat(text)
                                        if (isNaN(v))
                                            v = 10000
                                        if (v === host.simulationSettings.max_frequency)
                                            return
                                        host.simulationSettings = Object.assign({}, host.simulationSettings,
                                            { max_frequency: v })
                                        host.persistSimulationSettings()
                                    }
                                }

                                Label {
                                    text: qsTr("最低频率 (Hz)")
                                    color: Theme.textSecondary
                                    font.pixelSize: 12
                                    HoverHandler { id: simMinFreqLabelHover }
                                    ToolTip.visible: simMinFreqLabelHover.hovered
                                    ToolTip.delay: 300
                                    ToolTip.text: qsTr("仿真频率范围的最小值（Hz），需小于最高频率。")
                                }
                                LightField {
                                    id: minFreqField
                                    inputMethodHints: Qt.ImhFormattedNumbersOnly
                                    HoverHandler { id: simMinFreqFieldHover }
                                    ToolTip.visible: simMinFreqFieldHover.hovered
                                    ToolTip.delay: 600
                                    ToolTip.text: qsTr("例如 0.01 表示最低 10 mHz。")
                                    onTextChanged: {
                                        if (host._syncingSettingsFields)
                                            return
                                        var v = parseFloat(text)
                                        if (isNaN(v))
                                            v = 0.01
                                        if (v === host.simulationSettings.min_frequency)
                                            return
                                        host.simulationSettings = Object.assign({}, host.simulationSettings,
                                            { min_frequency: v })
                                        host.persistSimulationSettings()
                                    }
                                }

                                Label {
                                    text: qsTr("每十倍频程点数")
                                    color: Theme.textSecondary
                                    font.pixelSize: 12
                                    HoverHandler { id: simPerDecLabelHover }
                                    ToolTip.visible: simPerDecLabelHover.hovered
                                    ToolTip.delay: 300
                                    ToolTip.text: qsTr("每个十倍频程（decade）内的频率点数，越大曲线越密。范围 1~100。")
                                }
                                LightField {
                                    id: pointsPerDecadeField
                                    inputMethodHints: Qt.ImhDigitsOnly
                                    HoverHandler { id: simPerDecFieldHover }
                                    ToolTip.visible: simPerDecFieldHover.hovered
                                    ToolTip.delay: 600
                                    ToolTip.text: qsTr("例如 10 表示每个十倍频程 10 个点。")
                                    onTextChanged: {
                                        if (host._syncingSettingsFields)
                                            return
                                        var v = host.parseNumPerDecade(text, host.simulationSettings.num_per_decade)
                                        if (v === host.simulationSettings.num_per_decade)
                                            return
                                        host.simulationSettings = Object.assign({}, host.simulationSettings,
                                            { num_per_decade: v })
                                        host.persistSimulationSettings()
                                    }
                                    onEditingFinished: {
                                        var v = host.parseNumPerDecade(text, host.simulationSettings.num_per_decade)
                                        if (v !== host.simulationSettings.num_per_decade)
                                            host.simulationSettings = Object.assign({}, host.simulationSettings,
                                                { num_per_decade: v })
                                        text = String(v)
                                        host.persistSimulationSettings()
                                    }
                                }

                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.preferredHeight: host.formControlHeight + 4
                                spacing: 8

                                Button {
                                    Layout.fillWidth: true
                                    text: qsTr("执行")
                                    implicitHeight: host.formControlHeight
                                    enabled: !host.busy
                                    HoverHandler { id: simExecBtnHover }
                                    ToolTip.visible: simExecBtnHover.hovered
                                    ToolTip.delay: 400
                                    ToolTip.text: qsTr("按当前电路与频率设置计算仿真曲线，并叠加到右侧图表。")
                                    onClicked: {
                                        var settings = {
                                            cdc: host.simulationSettings.cdc,
                                            min_frequency: host.simulationSettings.min_frequency,
                                            max_frequency: host.simulationSettings.max_frequency,
                                            num_per_decade: host.simulationSettings.num_per_decade
                                        }
                                        host.showPlotLegend = true
                                        Qt.callLater(function() {
                                            host.performSimulationRequested(settings)
                                        })
                                    }
                                }
                                Button {
                                    Layout.fillWidth: true
                                    text: qsTr("重置")
                                    implicitHeight: host.formControlHeight
                                    HoverHandler { id: simResetBtnHover }
                                    ToolTip.visible: simResetBtnHover.hovered
                                    ToolTip.delay: 400
                                    ToolTip.text: qsTr("将电路与频率参数恢复为默认值。")
                                    onClicked: {
                                        var defaults = EisService.defaultSimulationSettings()
                                        host.simulationSettings = {
                                            cdc: defaults.cdc,
                                            basic_cdc: defaults.cdc,
                                            min_frequency: defaults.min_frequency,
                                            max_frequency: defaults.max_frequency,
                                            num_per_decade: defaults.num_per_decade
                                        }
                                        host.syncSettingsFields()
                                        host.circuitPreviewCdcText = host.simulationSettings.basic_cdc
                                                || host.simulationSettings.cdc || ""
                                        if (host.circuitPreviewCdcText.length > 0)
                                            EisService.scheduleCircuitPreviewLayout(host.circuitPreviewCdcText)
                                        host.persistSimulationSettings()
                                    }
                                }
                            }
                        }

                        SectionCard {
                            title: qsTr("数据与结果")
                            panelHeight: host.simResultsPanelHeight

                            GridLayout {
                                columns: 2
                                columnSpacing: 10
                                rowSpacing: 10
                                Layout.fillWidth: true

                                Label {
                                    text: qsTr("数据集")
                                    color: Theme.textSecondary
                                    font.pixelSize: 12
                                    HoverHandler { id: simDsLabelHover }
                                    ToolTip.visible: simDsLabelHover.hovered
                                    ToolTip.delay: 300
                                    ToolTip.text: qsTr("可选：选择一个真实数据集，与仿真曲线在图上对比。")
                                }
                                ComboBox {
                                    Layout.fillWidth: true
                                    implicitHeight: host.formControlHeight
                                    topPadding: 0
                                    bottomPadding: 0
                                    model: {
                                        var labels = host.dataSetComboLabels()
                                        return labels.length > 0 ? labels : [qsTr("（未加载）")]
                                    }
                                    enabled: (host.dataSetSummaries || []).length > 0
                                    currentIndex: Math.max(0, host.activeDatasetIndex())
                                    onActivated: {
                                        var summaries = host.dataSetSummaries || []
                                        if (currentIndex >= 0 && currentIndex < summaries.length)
                                            host.dataSetSelected(summaries[currentIndex].uuid)
                                    }
                                }

                                Label {
                                    text: qsTr("结果")
                                    color: Theme.textSecondary
                                    font.pixelSize: 12
                                    HoverHandler { id: simResultLabelHover }
                                    ToolTip.visible: simResultLabelHover.hovered
                                    ToolTip.delay: 300
                                    ToolTip.text: qsTr("已生成的仿真结果列表，切换后右侧图表与参数表会更新。")
                                }
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8
                                    ComboBox {
                                        Layout.fillWidth: true
                                        implicitHeight: host.formControlHeight
                                        topPadding: 0
                                        bottomPadding: 0
                                        model: host.simulationComboLabels()
                                        enabled: (host.simulationSummaries || []).length > 0
                                        currentIndex: host.activeSimulationIndex()
                                        onActivated: {
                                            var summaries = host.simulationSummaries || []
                                            if (currentIndex >= 0 && currentIndex < summaries.length)
                                                host.simulationResultSelected(String(summaries[currentIndex].uuid))
                                        }
                                    }
                                    Button {
                                        text: qsTr("删除")
                                        implicitHeight: host.formControlHeight
                                        enabled: host.activeSimulationResult
                                                 && host.activeSimulationResult.uuid !== undefined
                                        onClicked: host.deleteSimulationRequested(
                                                       String(host.activeSimulationResult.uuid))
                                    }
                                }

                                Label {
                                    text: qsTr("输出")
                                    color: Theme.textSecondary
                                    font.pixelSize: 12
                                    HoverHandler { id: simOutputLabelHover }
                                    ToolTip.visible: simOutputLabelHover.hovered
                                    ToolTip.delay: 300
                                    ToolTip.text: qsTr("选择要复制的内容格式（与 DearEIS Output 一致，仿真不含 statistics 项）。")
                                }
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8
                                    ComboBox {
                                        Layout.fillWidth: true
                                        implicitHeight: host.formControlHeight
                                        topPadding: 0
                                        bottomPadding: 0
                                        model: host.outputLabels
                                        currentIndex: host.outputComboIndex
                                        onActivated: host.outputComboIndex = currentIndex
                                    }
                                    Button {
                                        Layout.preferredWidth: host.cdcEditButtonWidth
                                        text: qsTr("复制")
                                        implicitHeight: host.formControlHeight
                                        enabled: host.activeSimulationResult
                                                 && host.activeSimulationResult.uuid !== undefined
                                        onClicked: host.copyOutputRequested(host.outputComboIndex)
                                    }
                                }

                            }
                        }

                        SectionCard {
                            title: qsTr("参数")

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
                                    Layout.preferredHeight: Math.min(360, Math.max(40, count * 30))
                                    clip: true
                                    model: host.parameterTableRows()
                                    ScrollBar.vertical: ScrollBar {
                                        policy: paramList.contentHeight > paramList.height
                                                ? ScrollBar.AlwaysOn : ScrollBar.AsNeeded
                                    }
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
                                    model: host.settingsSummaryRows()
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
                                    enabled: Object.keys(host.activeSimulationResult).length > 0
                                    HoverHandler { id: simApplyBtnHover }
                                    ToolTip.visible: simApplyBtnHover.hovered
                                    ToolTip.delay: 400
                                    ToolTip.text: qsTr("将当前仿真结果的电路与频率设置回填到上方表单，便于在此基础上再次仿真。")
                                    onClicked: host.applyActiveSimulationSettings()
                                }
                                Button {
                                    Layout.fillWidth: true
                                    text: qsTr("加载为数据集")
                                    implicitHeight: 30
                                    enabled: host.simulationRows.length > 0
                                    HoverHandler { id: simLoadAsDsBtnHover }
                                    ToolTip.visible: simLoadAsDsBtnHover.hovered
                                    ToolTip.delay: 400
                                    ToolTip.text: qsTr("将当前仿真结果作为新数据集载入，可指定噪声标准差（% × |Z|）。")
                                    onClicked: host.openLoadAsDataSetDialog()
                                }
                            }
                        }

                        Item { Layout.preferredHeight: 20 }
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
                        Layout.preferredHeight: host.circuitPreviewHeight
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

                            EisCircuitPreview {
                                width: simCircuitScroll.availableWidth
                                viewportMinWidth: simCircuitScroll.availableWidth
                                viewportMinHeight: simCircuitScroll.availableHeight
                                height: scrollContentHeight
                                cdc: host.circuitPreviewCdcText
                                suspendPaint: host.busy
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

                        EisPlotPanel {
                            id: simPlotPanel
                            anchors.fill: parent
                            theme: host.theme
                            // DearEIS: data markers + simulation markers + simulation line.
                            rows: host.cappedRowsForPlot(host.dataRows)
                            overlayRows: host.simulationRows
                            overlayMarkerRows: host.simulationMarkerRows
                            showDataSeries: (host.dataRows || []).length > 0
                            overlayDrivesYAxis: true
                            overlayFreqMinHz: host.simulationSettings.min_frequency
                            overlayFreqMaxHz: host.simulationSettings.max_frequency
                            overlayLegend: qsTr("仿真")
                            plotDataReady: host.plotDataReady
                            showLegend: host.showPlotLegend
                            suspendPaint: host.busy
                            showFrequency: true
                            emptyPlotMessage: host.busy
                                              ? qsTr("正在仿真…")
                                              : qsTr("点击「执行」后显示 Nyquist/Bode 图")

                            Connections {
                                target: host
                                function onSimulationRowsChanged() {
                                    simPlotPanel.axisLogic.resetAllPlotViews()
                                }
                            }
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
                                iconName: host.busy ? "activity" : "lineChart"
                                iconColor: Theme.textDisabled
                                strokeWidth: 1.5
                            }

                            Label {
                                Layout.fillWidth: true
                                text: simPlotPanel.emptyPlotMessage
                                color: host.busy ? Theme.textSecondary : Theme.textDisabled
                                font.pixelSize: 13
                                wrapMode: Text.WordWrap
                                horizontalAlignment: Text.AlignHCenter
                            }
                        }
                    }
                }
            }
        }

            EisHowToUseFooter {
                Layout.fillWidth: true
                Layout.leftMargin: 20
                Layout.rightMargin: 20
                Layout.bottomMargin: 12
                title: qsTr("如何使用：仿真")
                bullets: [
                    qsTr("在「电路」输入框填写 CDC 表达式（例如 R(RQ)(RQ)），或点「编辑」打开电路编辑器拖拽搭建。"),
                    qsTr("设置「最高频率 / 最低频率 / 每十倍频程点数」，仿真将按对数间隔生成频率栅格。"),
                    qsTr("点「执行」生成仿真曲线；可在「数据集」下拉选择真实数据以与仿真对比（图中「数据」散点 + 「仿真」曲线）。"),
                    qsTr("「加载为数据集」可将当前仿真结果（可选加噪声）作为新数据集载入，便于后续拟合。"),
                    qsTr("参数表中列出电路各元件的参数值；设置摘要展示当前仿真配置。")
                ]
            }
        }
    }

}
