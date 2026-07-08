pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.EIS 1.0

Rectangle {
    id: sidebarRoot

    required property var host

    property alias cdcField: cdcField
    property alias maxNfevField: maxNfevField
    property alias timeoutField: timeoutField

    Layout.preferredWidth: host.sidebarWidth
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
            Layout.preferredHeight: host.fitSettingsPanelHeight - 20
            Layout.minimumHeight: host.fitSettingsPanelHeight - 16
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
                    columnSpacing: 10
                    rowSpacing: 10
                    Layout.fillWidth: true

                    Label {
                        text: qsTr("电路")
                        color: Theme.textSecondary
                        font.pixelSize: 12
                        HoverHandler { id: fitCdcLabelHover }
                        ToolTip.visible: fitCdcLabelHover.hovered
                        ToolTip.delay: 300
                        ToolTip.text: qsTr("待拟合的等效电路（CDC 语法或电路编辑器生成），例如 R(RQ)(RQ)。")
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        TextField {
                            id: cdcField
                            Layout.fillWidth: true
                            implicitHeight: host.formControlHeight
                            color: Theme.textPrimary
                            placeholderText: qsTr("例如 R(RQ)(RQ)")
                            placeholderTextColor: Theme.textDisabled
                            background: Rectangle {
                                radius: 4
                                color: "#FFFFFF"
                                border.color: "#D1D9E5"
                            }
                            HoverHandler { id: fitCdcFieldHover }
                            ToolTip.visible: fitCdcFieldHover.hovered
                            ToolTip.delay: 600
                            ToolTip.text: qsTr("CDC 语法：R=电阻，C=电容，L=电感，Q=常相位元件，[ ] 串联，( ) 并联。")
                            onTextChanged: {
                                if (text !== host.fitSettings.cdc)
                                    host.fitSettings.cdc = text
                                if (host.activeFitUuid.length === 0) {
                                    host.circuitPreviewCdcText = text
                                    if (text.length > 0)
                                        EisService.scheduleCircuitPreviewLayout(text)
                                }
                                host.persistFitSettings()
                            }
                            Keys.onReturnPressed: host.parseCdcField()
                            Keys.onEnterPressed: host.parseCdcField()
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
                            ToolTip.text: qsTr("打开电路编辑器：拖拽元件节点搭建电路，自动生成 CDC。")
                            onClicked: host.showCircuitEditor()
                        }
                    }

                    Label {
                        text: qsTr("方法")
                        color: Theme.textSecondary
                        font.pixelSize: 12
                        HoverHandler { id: fitMethodLabelHover }
                        ToolTip.visible: fitMethodLabelHover.hovered
                        ToolTip.delay: 300
                        ToolTip.text: qsTr("拟合方法：自动（并行尝试后选最优）/ Levenberg-Marquardt / 最小二乘 / BFGS。")
                    }
                    ComboBox {
                        Layout.fillWidth: true
                        implicitHeight: host.formControlHeight
                        topPadding: 0
                        bottomPadding: 0
                        model: host.methodLabels
                        currentIndex: host.methodComboIndexCached
                        onActivated: {
                            host.methodComboIndexCached = currentIndex
                            host.fitSettings.method = host.methodValues[currentIndex]
                            host.persistFitSettings()
                        }
                    }

                    Label {
                        text: qsTr("权重")
                        color: Theme.textSecondary
                        font.pixelSize: 12
                        HoverHandler { id: fitWeightLabelHover }
                        ToolTip.visible: fitWeightLabelHover.hovered
                        ToolTip.delay: 300
                        ToolTip.text: qsTr("权重函数：自动 / 比例（∝|Z|）/ 模值 / 均匀 / Boukamp。影响残差加权方式。")
                    }
                    ComboBox {
                        Layout.fillWidth: true
                        implicitHeight: host.formControlHeight
                        topPadding: 0
                        bottomPadding: 0
                        model: host.weightLabels
                        currentIndex: host.weightComboIndexCached
                        onActivated: {
                            host.weightComboIndexCached = currentIndex
                            host.fitSettings.weight = host.weightValues[currentIndex]
                            host.persistFitSettings()
                        }
                    }

                    Label {
                        text: qsTr("最大函数求值次数")
                        color: Theme.textSecondary
                        font.pixelSize: 12
                        HoverHandler { id: fitNfevLabelHover }
                        ToolTip.visible: fitNfevLabelHover.hovered
                        ToolTip.delay: 300
                        ToolTip.text: qsTr("拟合迭代的最大函数求值次数，0 表示不限制。达到上限后即使未收敛也会停止。")
                    }
                    TextField {
                        id: maxNfevField
                        Layout.fillWidth: true
                        implicitHeight: host.formControlHeight
                        color: Theme.textPrimary
                        placeholderTextColor: Theme.textDisabled
                        inputMethodHints: Qt.ImhDigitsOnly
                        background: Rectangle {
                            radius: 4
                            color: "#FFFFFF"
                            border.color: "#D1D9E5"
                        }
                        HoverHandler { id: fitNfevFieldHover }
                        ToolTip.visible: fitNfevFieldHover.hovered
                        ToolTip.delay: 600
                        ToolTip.text: qsTr("例如 1000，超过此次数未收敛即停止。")
                        onEditingFinished: host.commitNumericFitFields()
                    }

                    Label {
                        text: qsTr("超时")
                        color: Theme.textSecondary
                        font.pixelSize: 12
                        HoverHandler { id: fitTimeoutLabelHover }
                        ToolTip.visible: fitTimeoutLabelHover.hovered
                        ToolTip.delay: 300
                        ToolTip.text: qsTr("单次拟合的最大耗时（秒），0 表示不限制。超时后返回当前最优解。")
                    }
                    TextField {
                        id: timeoutField
                        Layout.fillWidth: true
                        implicitHeight: host.formControlHeight
                        color: Theme.textPrimary
                        placeholderTextColor: Theme.textDisabled
                        inputMethodHints: Qt.ImhDigitsOnly
                        background: Rectangle {
                            radius: 4
                            color: "#FFFFFF"
                            border.color: "#D1D9E5"
                        }
                        HoverHandler { id: fitTimeoutFieldHover }
                        ToolTip.visible: fitTimeoutFieldHover.hovered
                        ToolTip.delay: 600
                        ToolTip.text: qsTr("单位秒，0=不限。")
                        onEditingFinished: host.commitNumericFitFields()
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: host.formControlHeight + 4
                    spacing: 8
                    Button {
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: host.formControlHeight
                        text: "?"
                        flat: true
                        ToolTip.visible: hovered
                        ToolTip.text: qsTr("使用当前电路与算法设置对所选数据集执行拟合。")
                    }
                    Button {
                        Layout.fillWidth: true
                        text: qsTr("执行")
                        implicitHeight: host.formControlHeight
                        enabled: !host.uiBlocked && host.dataRows.length > 0
                        onClicked: host.triggerExecuteFit()
                    }
                    Button {
                        Layout.preferredWidth: 52
                        text: qsTr("批量")
                        implicitHeight: host.formControlHeight
                        enabled: !host.uiBlocked && host.dataSetSummaries.length > 0
                        ToolTip.visible: hovered
                        ToolTip.text: qsTr("对多个数据集依次执行相同设置的拟合。")
                        onClicked: host.openBatchFitDialog()
                    }
                    Button {
                        Layout.preferredWidth: 72
                        text: qsTr("重置")
                        implicitHeight: host.formControlHeight
                        onClicked: {
                            host.fitSettings = EisService.defaultFitSettings()
                            cdcField.text = host.fitSettings.cdc
                            host.syncNumericFitFields()
                            host.syncMethodWeightIndices()
                            host.persistFitSettings()
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 130
            Layout.minimumHeight: 118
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
                    Layout.preferredHeight: host.formControlHeight
                    spacing: 8
                    Label {
                        Layout.preferredWidth: host.formLabelWidth
                        text: qsTr("数据集")
                        color: Theme.textSecondary
                        font.pixelSize: 12
                        HoverHandler { id: fitDsLabelHover }
                        ToolTip.visible: fitDsLabelHover.hovered
                        ToolTip.delay: 300
                        ToolTip.text: qsTr("选择用于拟合的实验数据集；切换后图表中的「数据」散点会更新。")
                    }
                    ComboBox {
                        Layout.fillWidth: true
                        implicitHeight: host.formControlHeight
                        topPadding: 0
                        bottomPadding: 0
                        model: host.dataSetComboModel
                        currentIndex: host.dataSetComboIndex
                        onActivated: {
                            if (host._refreshingCombos) return
                            host.dataSetComboIndex = currentIndex
                            if (currentIndex >= 0 && currentIndex < host.dataSetSummaries.length)
                                host.dataSetSelected(host.dataSetSummaries[currentIndex].uuid)
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: host.formControlHeight
                    spacing: 8
                    Label {
                        Layout.preferredWidth: host.formLabelWidth
                        text: qsTr("结果")
                        color: Theme.textSecondary
                        font.pixelSize: 12
                        HoverHandler { id: fitResultLabelHover }
                        ToolTip.visible: fitResultLabelHover.hovered
                        ToolTip.delay: 300
                        ToolTip.text: qsTr("已生成的拟合结果列表，切换后图表中「拟合」曲线、参数表与统计信息会更新。")
                    }
                    ComboBox {
                        Layout.fillWidth: true
                        implicitHeight: host.formControlHeight
                        topPadding: 0
                        bottomPadding: 0
                        model: host.fitComboModel
                        enabled: host.fitSummaries.length > 0
                        currentIndex: host.fitComboIndex
                        onActivated: {
                            if (host._refreshingCombos) return
                            host.fitComboIndex = currentIndex
                            if (currentIndex >= 0 && currentIndex < host.fitSummaries.length) {
                                host.fitResultSelected(host.fitSummaries[currentIndex].uuid)
                                host.syncFitSettingsFromActiveResult()
                            }
                        }
                    }
                    Button {
                        Layout.preferredWidth: host.cdcEditButtonWidth
                        text: qsTr("删除")
                        implicitHeight: host.formControlHeight
                        enabled: host.activeFitUuid.length > 0
                        HoverHandler { id: fitDeleteBtnHover }
                        ToolTip.visible: fitDeleteBtnHover.hovered
                        ToolTip.delay: 400
                        ToolTip.text: qsTr("删除当前选中的拟合结果。")
                        onClicked: host.deleteFitRequested(host.activeFitUuid)
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: host.formControlHeight
                    spacing: 8
                    Label {
                        Layout.preferredWidth: host.formLabelWidth
                        text: qsTr("输出")
                        color: Theme.textSecondary
                        font.pixelSize: 12
                        HoverHandler { id: fitOutputLabelHover }
                        ToolTip.visible: fitOutputLabelHover.hovered
                        ToolTip.delay: 300
                        ToolTip.text: qsTr("选择要复制的内容格式（与 DearEIS Output 一致）：CDC、CSV/JSON 表格、SymPy、LaTeX、SVG 电路图等。")
                    }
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
                        enabled: host.activeFitUuid.length > 0
                        HoverHandler { id: fitCopyBtnHover }
                        ToolTip.visible: fitCopyBtnHover.hovered
                        ToolTip.delay: 400
                        ToolTip.text: qsTr("将当前输出格式的电路字符串复制到剪贴板。")
                        onClicked: host.copyOutputRequested(host.outputComboIndex)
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
                enabled: !host.uiBlocked
                opacity: host.uiBlocked ? 0.72 : 1
                fitValidityMessage: host.fitValidityMessage
                parameterRows: host.uiBlocked && host._frozenParameterRows
                    ? host._frozenParameterRows : host.parameterRows
                statisticsRows: host.uiBlocked && host._frozenStatisticsRows
                    ? host._frozenStatisticsRows : host.statisticsRows
                settingsRows: host.uiBlocked && host._frozenSettingsRows
                    ? host._frozenSettingsRows : host.settingsRows
                hasFitResult: host.hasFitResult
                hasFitMask: host.activeFitResult && host.activeFitResult.mask
                        && Object.keys(host.activeFitResult.mask).length > 0
                onApplyFittedAsInitialRequested: host.applyFittedValuesAsInitial()
                onApplySettingsRequested: {
                    host.syncFitSettingsFromActiveResult()
                    host.applyFitSettingsRequested(host.fitSettings)
                }
                onApplyMaskRequested: host.applyFitMaskRequested()
            }

            Rectangle {
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.topMargin: 8
                visible: host.uiBlocked
                z: 1
                radius: 4
                color: "#E8EEF5"
                border.color: "#C5D0DC"
                border.width: 1
                implicitWidth: fitBusyBadgeLabel.implicitWidth + 16
                implicitHeight: fitBusyBadgeLabel.implicitHeight + 8
                Label {
                    id: fitBusyBadgeLabel
                    anchors.centerIn: parent
                    text: qsTr("正在拟合…")
                    color: Theme.textSecondary
                    font.pixelSize: 12
                }
            }
        }
    }

    function applyFitOutputFromRevision() {
        host._fitUiStep = 0
        fitUiApplyTimer.restart()
    }

    function restartFitRevisionUiTimer() {
        fitRevisionUiTimer.restart()
    }

    Timer {
        id: fitUiApplyTimer
        interval: 180
        repeat: true
        onTriggered: {
            if (host._fitUiStep === 0) {
                host.updateCircuitPreviewCdcText()
                host.rebuildFitComboLabelsOnly()
                host._fitUiStep = 1
            } else if (host._fitUiStep === 1) {
                host.parameterRows = host.parameterRowsCache.length > 0 ? host.parameterRowsCache : []
                host._fitUiStep = 2
            } else if (host._fitUiStep === 2) {
                host.statisticsRows = host.statisticsTableRows()
                host._fitUiStep = 3
            } else {
                host.settingsRows = host.settingsTableRows()
                host._fitUiStep = 0
                stop()
            }
        }
    }

    Timer {
        id: fitRevisionUiTimer
        interval: 200
        repeat: false
        onTriggered: sidebarRoot.applyFitOutputFromRevision()
    }
}
