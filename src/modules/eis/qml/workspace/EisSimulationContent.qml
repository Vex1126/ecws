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
                Layout.preferredWidth: host.sidebarWidth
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
                            panelHeight: host.simSettingsPanelHeight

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
                                            if (host._syncingSettingsFields || text === host.simulationSettings.cdc)
                                                return
                                            host.simulationSettings = Object.assign({}, host.simulationSettings, {
                                                cdc: text,
                                                basic_cdc: text
                                            })
                                            host.circuitPreviewCdcText = text
                                            if (text.length > 0)
                                                EisService.scheduleCircuitPreviewLayout(text)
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

                                Label { text: qsTr("最高频率 (Hz)"); color: Theme.textSecondary; font.pixelSize: 12 }
                                LightField {
                                    id: maxFreqField
                                    inputMethodHints: Qt.ImhFormattedNumbersOnly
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
                                    }
                                }

                                Label { text: qsTr("最低频率 (Hz)"); color: Theme.textSecondary; font.pixelSize: 12 }
                                LightField {
                                    id: minFreqField
                                    inputMethodHints: Qt.ImhFormattedNumbersOnly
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
                                    }
                                }

                                Label { text: qsTr("每十倍频程点数"); color: Theme.textSecondary; font.pixelSize: 12 }
                                LightField {
                                    id: pointsPerDecadeField
                                    inputMethodHints: Qt.ImhDigitsOnly
                                    onTextChanged: {
                                        if (host._syncingSettingsFields)
                                            return
                                        var v = host.parseNumPerDecade(text, host.simulationSettings.num_per_decade)
                                        if (v === host.simulationSettings.num_per_decade)
                                            return
                                        host.simulationSettings = Object.assign({}, host.simulationSettings,
                                            { num_per_decade: v })
                                    }
                                    onEditingFinished: {
                                        var v = host.parseNumPerDecade(text, host.simulationSettings.num_per_decade)
                                        if (v !== host.simulationSettings.num_per_decade)
                                            host.simulationSettings = Object.assign({}, host.simulationSettings,
                                                { num_per_decade: v })
                                        text = String(v)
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
                                    onClicked: {
                                        host.simulationSettings = host.defaultSimulationSettings()
                                        host.syncSettingsFields()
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

                                Label { text: qsTr("数据集"); color: Theme.textSecondary; font.pixelSize: 12 }
                                ComboBox {
                                    Layout.fillWidth: true
                                    implicitHeight: host.formControlHeight
                                    topPadding: 0
                                    bottomPadding: 0
                                    model: host.dataSetComboLabels()
                                    currentIndex: Math.max(0, host.activeDatasetIndex())
                                    onActivated: {
                                        var summaries = host.dataSetSummaries || []
                                        if (currentIndex >= 0 && currentIndex < summaries.length)
                                            host.dataSetSelected(summaries[currentIndex].uuid)
                                    }
                                }

                                Label { text: qsTr("结果"); color: Theme.textSecondary; font.pixelSize: 12 }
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
                                    onClicked: host.applyActiveSimulationSettings()
                                }
                                Button {
                                    Layout.fillWidth: true
                                    text: qsTr("加载为数据集")
                                    implicitHeight: 30
                                    enabled: host.simulationRows.length > 0
                                    onClicked: host.openLoadAsDataSetDialog()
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
    }

}
