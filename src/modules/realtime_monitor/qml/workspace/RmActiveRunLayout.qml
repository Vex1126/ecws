import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.RealtimeMonitor 1.0

RowLayout {
    id: root
    property var host
    Layout.fillWidth: true
    Layout.fillHeight: true
    spacing: 0
    clip: true
            RowLayout {
                spacing: 0
                clip: true

                // 左侧步骤列表
                Rectangle {
                    Layout.preferredWidth: 256
                    Layout.fillHeight: true
                    color: RmDialogTheme.cardBg
                    clip: true

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 0

                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: summaryCol.height + 32

                            Column {
                                id: summaryCol
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 16
                                spacing: 8

                                RowLayout {
                                    width: parent.width
                                    spacing: 8
                                    SVG {
                                        visible: host.channelState.isError === true
                                        width: 14; height: 14
                                        iconName: "alert"
                                        iconColor: RmDialogTheme.dangerColor
                                    }
                                    Rectangle {
                                        visible: !host.channelState.isError && host.channelState.isPaused
                                        width: 8; height: 8; radius: 4
                                        color: RmDialogTheme.warningColor
                                    }
                                    Rectangle {
                                        visible: !host.channelState.isError && !host.channelState.isPaused && host.channelState.isRunning
                                        width: 8; height: 8; radius: 4
                                        color: RmDialogTheme.successColor
                                        SequentialAnimation on opacity {
                                            running: visible
                                            loops: Animation.Infinite
                                            NumberAnimation { to: 0.35; duration: 700 }
                                            NumberAnimation { to: 1.0; duration: 700 }
                                        }
                                    }
                                    Label {
                                        Layout.fillWidth: true
                                        text: String(host.channelState.sequenceName || "")
                                        font.pixelSize: 13
                                        font.weight: Font.Medium
                                        color: RmDialogTheme.fgColor
                                        elide: Text.ElideRight
                                    }
                                }

                                Label {
                                    width: parent.width
                                    text: host.channelState.isError
                                          ? qsTr("异常中断 · %1 / %2 步").arg(Number(host.channelState.currentStepIndex) + 1).arg((host.channelState.steps || []).length)
                                          : host.channelState.isPaused
                                            ? qsTr("已暂停 · %1 / %2 步").arg(Number(host.channelState.currentStepIndex) + 1).arg((host.channelState.steps || []).length)
                                            : qsTr("运行中 · %1 / %2 步").arg(Number(host.channelState.currentStepIndex) + 1).arg((host.channelState.steps || []).length)
                                    font.pixelSize: 11
                                    color: host.channelState.isError ? RmDialogTheme.dangerColor : RmDialogTheme.mutedColor
                                }

                                Label {
                                    visible: host.channelState.isError === true
                                    width: parent.width
                                    text: String(host.channelState.errorMsg || "")
                                    font.pixelSize: 11
                                    color: RmDialogTheme.dangerColor
                                    wrapMode: Text.WordWrap
                                }

                                Rectangle {
                                    width: parent.width
                                    height: 6
                                    radius: 3
                                    color: "#F2F3F5"
                                    Rectangle {
                                        height: parent.height
                                        radius: 3
                                        width: {
                                            var total = (host.channelState.steps || []).length
                                            if (total <= 0) return 0
                                            return parent.width * (Number(host.channelState.currentStepIndex) + 1) / total
                                        }
                                        color: host.channelState.isError ? RmDialogTheme.dangerColor : (host.channelState.isPaused ? RmDialogTheme.warningColor : RmDialogTheme.successColor)
                                        Behavior on width { NumberAnimation { duration: 700 } }
                                    }
                                }
                            }

                            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: RmDialogTheme.borderColor }
                        }

                        ScrollView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumHeight: 0
                            clip: true
                            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

                            Column {
                                width: parent.width
                                Repeater {
                                    model: host.channelState.steps || []
                                    RmStepListItem {
                                        width: parent.width
                                        step: modelData
                                        selected: host.selectedStep && host.selectedStep.id === modelData.id
                                        isCurrent: index === Number(host.channelState.currentStepIndex)
                                        isDone: index < Number(host.channelState.currentStepIndex)
                                        onClicked: host.selectedStep = modelData
                                    }
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 60
                            Layout.margins: 12
                            spacing: 8

                            Rectangle {
                                visible: host.channelState.isRunning && !host.channelState.isError
                                Layout.fillWidth: true
                                Layout.preferredHeight: 36
                                radius: 8
                                color: host.channelState.isPaused
                                       ? (resumeMouse.containsMouse ? "#009A00" : RmDialogTheme.successColor)
                                       : (pauseMouse.containsMouse ? "#E69900" : RmDialogTheme.warningColor)
                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    SVG {
                                        width: 14; height: 14
                                        iconName: host.channelState.isPaused ? "play" : "pause"
                                        iconColor: "#FFFFFF"
                                    }
                                    Label {
                                        text: host.channelState.isPaused ? qsTr("继续") : qsTr("暂停")
                                        font.pixelSize: 13
                                        color: "#FFFFFF"
                                    }
                                }
                                MouseArea {
                                    id: pauseMouse
                                    visible: !host.channelState.isPaused
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: host.pauseActiveChannel()
                                }
                                MouseArea {
                                    id: resumeMouse
                                    visible: host.channelState.isPaused
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: host.resumeActiveChannel()
                                }
                            }

                            Rectangle {
                                visible: host.channelState.isRunning && !host.channelState.isError
                                Layout.fillWidth: true
                                Layout.preferredHeight: 36
                                radius: 8
                                color: stopMouse.containsMouse ? "#D93636" : RmDialogTheme.dangerColor
                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    SVG { width: 14; height: 14; iconName: "windowMaximize"; iconColor: "#FFFFFF" }
                                    Label { text: qsTr("终止"); font.pixelSize: 13; color: "#FFFFFF" }
                                }
                                MouseArea {
                                    id: stopMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: if (host) host.openStopConfirmDialog()
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 1
                            color: RmDialogTheme.borderColor
                        }
                    }

                    Rectangle { anchors.top: parent.top; anchors.right: parent.right; width: 1; height: parent.height; color: RmDialogTheme.borderColor }
                }

                // 参数面板
                Rectangle {
                    Layout.preferredWidth: host.paramPanelOpen ? 224 : 32
                    Layout.fillHeight: true
                    color: RmDialogTheme.cardBg
                    clip: true

                    Behavior on Layout.preferredWidth { NumberAnimation { duration: 200 } }

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 0

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 44
                            spacing: 0

                            Label {
                                visible: host.paramPanelOpen
                                Layout.leftMargin: 16
                                text: qsTr("步骤参数")
                                font.pixelSize: 13
                                font.weight: Font.Medium
                                color: RmDialogTheme.fgColor
                            }

                            Item { Layout.fillWidth: true }

                            Rectangle {
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 44
                                color: foldMouse.containsMouse ? "#F5F5F5" : "transparent"
                                SVG {
                                    anchors.centerIn: parent
                                    width: 16; height: 16
                                    iconName: host.paramPanelOpen ? "chevronLeft" : "chevronRight"
                                    iconColor: RmDialogTheme.mutedColor
                                }
                                MouseArea {
                                    id: foldMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: host.paramPanelOpen = !host.paramPanelOpen
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 1
                            color: RmDialogTheme.borderColor
                        }

                        RmParamPanel {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumHeight: 0
                            visible: host.paramPanelOpen
                            step: host.selectedStep
                        }
                    }

                    Rectangle { anchors.top: parent.top; anchors.right: parent.right; width: 1; height: parent.height; color: RmDialogTheme.borderColor }
                }

                // 右侧绘图
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumWidth: 0
                    spacing: 0
                    clip: true

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 48
                        color: RmDialogTheme.cardBg

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 16
                            anchors.rightMargin: 16
                            spacing: 8

                            SVG { width: 16; height: 16; iconName: "activity"; iconColor: Theme.inesaPrimaryBlue }
                            Label { text: qsTr("实时采样"); font.pixelSize: 13; font.weight: Font.Medium; color: RmDialogTheme.fgColor }

                            Rectangle {
                                visible: !host.channelState.isPaused && host.channelState.isRunning
                                radius: 10
                                color: "#1A00B42A"
                                border.width: 1
                                border.color: "#4D00B42A"
                                Layout.preferredHeight: 20
                                Layout.preferredWidth: liveTag.implicitWidth + 16
                                Label {
                                    id: liveTag
                                    anchors.centerIn: parent
                                    text: "LIVE"
                                    font.pixelSize: 10
                                    color: RmDialogTheme.successColor
                                }
                            }

                            Item { Layout.fillWidth: true }

                            Item {
                                Layout.preferredHeight: 36
                                Layout.preferredWidth: chartSettingsBtn.implicitWidth + 24

                                Rectangle {
                                    id: chartSettingsBtn
                                    anchors.fill: parent
                                    radius: 8
                                    border.width: 1
                                    border.color: RmDialogTheme.borderColor
                                    color: chartSetMouse.containsMouse ? "#F5F5F5" : "#FFFFFF"
                                    RowLayout {
                                        anchors.centerIn: parent
                                        anchors.margins: 12
                                        spacing: 6
                                        SVG { width: 14; height: 14; iconName: "settings"; iconColor: RmDialogTheme.fgColor }
                                        Label { text: qsTr("图形设置"); font.pixelSize: 12; color: RmDialogTheme.fgColor }
                                    }
                                    MouseArea {
                                        id: chartSetMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: host.showChartSettings = !host.showChartSettings
                                    }
                                }

                                RmChartSettingsPanel {
                                    visible: host.showChartSettings
                                    anchors.top: parent.bottom
                                    anchors.right: parent.right
                                    anchors.topMargin: 8
                                    z: 30
                                    settings: host.chartSettings
                                    onSettingsPatched: function(patch) { RealtimeMonitorStore.patchChartSettings(patch) }
                                    onCloseRequested: host.showChartSettings = false
                                }
                            }
                        }

                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: RmDialogTheme.borderColor }
                    }

                    ScrollView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumHeight: 0
                        clip: true
                        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                        contentWidth: availableWidth

                        Item {
                            width: parent.width
                            height: host.chartHeight + summaryRow.implicitHeight + 40

                            RmLineChart {
                                id: lineChart
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.topMargin: 16
                                anchors.leftMargin: 16
                                anchors.rightMargin: 16
                                height: host.chartHeight
                                dataPoints: host.chartData
                                showGrid: chartSettings.showGrid !== false
                                darkBg: chartSettings.darkBg === true
                                fontSize: Number(chartSettings.fontSize || 11)
                            }

                            RowLayout {
                                id: summaryRow
                                anchors.top: lineChart.bottom
                                anchors.topMargin: 12
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.leftMargin: 16
                                anchors.rightMargin: 16
                                spacing: 24

                                RowLayout {
                                    spacing: 8
                                    Rectangle { width: 10; height: 10; radius: 5; color: RmDialogTheme.seriesCurrent }
                                    Label { text: qsTr("电流"); font.pixelSize: 11; color: RmDialogTheme.mutedColor }
                                    Label {
                                        text: host.chartData.length
                                              ? Number(host.chartData[host.chartData.length - 1].current).toFixed(3) + " \u03BCA"
                                              : "--"
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        color: RmDialogTheme.fgColor
                                    }
                                }

                                RowLayout {
                                    spacing: 8
                                    Rectangle { width: 10; height: 10; radius: 5; color: RmDialogTheme.seriesVoltage }
                                    Label { text: qsTr("电位"); font.pixelSize: 11; color: RmDialogTheme.mutedColor }
                                    Label {
                                        text: host.chartData.length
                                              ? Number(host.chartData[host.chartData.length - 1].voltage).toFixed(3) + " V"
                                              : "--"
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        color: RmDialogTheme.fgColor
                                    }
                                }

                                Label {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignRight
                                    text: host.chartData.length + qsTr(" 采样点")
                                    font.pixelSize: 10
                                    color: RmDialogTheme.mutedColor
                                }
                            }
                        }
                    }
                }
            }
}
