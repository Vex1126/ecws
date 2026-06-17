pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.EIS 1.0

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

                    Label { text: qsTr("电路"); color: Theme.textSecondary; font.pixelSize: 12 }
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
                            onTextChanged: {
                                if (text !== host.fitSettings.cdc)
                                    host.fitSettings.cdc = text
                                if (host.activeFitUuid.length === 0) {
                                    host.circuitPreviewCdcText = text
                                    if (text.length > 0)
                                        EisService.scheduleCircuitPreviewLayout(text)
                                }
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
                            ToolTip.text: qsTr("打开电路编辑器")
                            onClicked: host.showCircuitEditor()
                        }
                    }

                    Label { text: qsTr("方法"); color: Theme.textSecondary; font.pixelSize: 12 }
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
                        }
                    }

                    Label { text: qsTr("权重"); color: Theme.textSecondary; font.pixelSize: 12 }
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
                        }
                    }

                    Label { text: qsTr("最大函数求值次数"); color: Theme.textSecondary; font.pixelSize: 12 }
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
                        onEditingFinished: host.commitNumericFitFields()
                    }

                    Label { text: qsTr("超时"); color: Theme.textSecondary; font.pixelSize: 12 }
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
                        Layout.preferredWidth: 72
                        text: qsTr("重置")
                        implicitHeight: host.formControlHeight
                        onClicked: {
                            host.fitSettings = host.defaultFitSettings()
                            cdcField.text = host.fitSettings.cdc
                            host.syncNumericFitFields()
                            host.syncMethodWeightIndices()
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
                    Label { Layout.preferredWidth: host.formLabelWidth; text: qsTr("数据集"); color: Theme.textSecondary; font.pixelSize: 12 }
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
                    Label { Layout.preferredWidth: host.formLabelWidth; text: qsTr("结果"); color: Theme.textSecondary; font.pixelSize: 12 }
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
                        onClicked: host.deleteFitRequested(host.activeFitUuid)
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: host.formControlHeight
                    spacing: 8
                    Label { Layout.preferredWidth: host.formLabelWidth; text: qsTr("输出"); color: Theme.textSecondary; font.pixelSize: 12 }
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
                // Do NOT toggle visible — 3× Repeater teardown on uiBlocked re-entered QML
                // and overflowed primary-host stack (dataset tab has no such panel).
                enabled: !host.uiBlocked
                opacity: host.uiBlocked ? 0.72 : 1
                parameterRows: host.uiBlocked && host._frozenParameterRows
                    ? host._frozenParameterRows : host.parameterRows
                statisticsRows: host.uiBlocked && host._frozenStatisticsRows
                    ? host._frozenStatisticsRows : host.statisticsRows
                settingsRows: host.uiBlocked && host._frozenSettingsRows
                    ? host._frozenSettingsRows : host.settingsRows
                hasFitResult: host.hasFitResult
                onApplyFittedAsInitialRequested: host.applyFitSettingsRequested(host.fitSettings)
                onApplySettingsRequested: {
                    host.syncFitSettingsFromActiveResult()
                    host.applyFitSettingsRequested(host.fitSettings)
                }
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
