import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.RealtimeMonitor 1.0

RowLayout {
    id: root
    property var host
    readonly property var _emptyChannelState: ({
        channelId: 0,
        sequenceName: "",
        steps: [],
        currentStepIndex: 0,
        isRunning: false,
        isPaused: false,
        isError: false,
        errorMsg: ""
    })
    readonly property var channelState: {
        if (!host)
            return _emptyChannelState
        var state = host.channelState
        return state ? state : _emptyChannelState
    }
    readonly property int currentStepIndex: Number(channelState.currentStepIndex || 0)
    Layout.fillWidth: true
    Layout.fillHeight: true
    spacing: 0
    clip: true

    // ── 左侧：步骤列表 ──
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
                                        visible: channelState.isError === true
                                        width: 14; height: 14
                                        iconName: "alert"
                                        iconColor: RmDialogTheme.dangerColor
                                    }
                                    Rectangle {
                                        visible: !channelState.isError && channelState.isPaused
                                        width: 8; height: 8; radius: 4
                                        color: RmDialogTheme.warningColor
                                    }
                                    Rectangle {
                                        visible: !channelState.isError && !channelState.isPaused && channelState.isRunning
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
                                        text: String(channelState.sequenceName || "")
                                        font.pixelSize: 13
                                        font.weight: Font.Medium
                                        color: RmDialogTheme.fgColor
                                        elide: Text.ElideRight
                                    }
                                }

                                Label {
                                    width: parent.width
                                    text: channelState.isError
                                          ? qsTr("异常中断 · %1 / %2 步").arg(Number(channelState.currentStepIndex) + 1).arg((channelState.steps || []).length)
                                          : channelState.isPaused
                                            ? qsTr("已暂停 · %1 / %2 步").arg(Number(channelState.currentStepIndex) + 1).arg((channelState.steps || []).length)
                                            : qsTr("运行中 · %1 / %2 步").arg(Number(channelState.currentStepIndex) + 1).arg((channelState.steps || []).length)
                                    font.pixelSize: 11
                                    color: channelState.isError ? RmDialogTheme.dangerColor : RmDialogTheme.mutedColor
                                }

                                Label {
                                    visible: channelState.isError === true
                                    width: parent.width
                                    text: String(channelState.errorMsg || "")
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
                                            var total = (channelState.steps || []).length
                                            if (total <= 0) return 0
                                            return parent.width * (Number(channelState.currentStepIndex) + 1) / total
                                        }
                                        color: channelState.isError ? RmDialogTheme.dangerColor : (channelState.isPaused ? RmDialogTheme.warningColor : RmDialogTheme.successColor)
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
                                    model: channelState.steps || []
                                    RmStepListItem {
                                        width: parent.width
                                        step: modelData
                                        selected: root.host && String(root.host.selectedStepId) === String(modelData.id)
                                        isCurrent: index === root.currentStepIndex
                                        isDone: index < root.currentStepIndex
                                        onClicked: {
                                            if (root.host)
                                                root.host.selectedStepId = String(modelData.id)
                                        }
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
                                Layout.fillWidth: true
                                Layout.preferredHeight: 36
                                radius: 8
                                color: channelState.isPaused
                                       ? (resumeMouse.containsMouse ? "#009A00" : RmDialogTheme.successColor)
                                       : (pauseMouse.containsMouse ? "#E69900" : RmDialogTheme.warningColor)
                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    SVG {
                                        width: 14; height: 14
                                        iconName: channelState.isPaused ? "play" : "pause"
                                        iconColor: "#FFFFFF"
                                    }
                                    Label {
                                        text: channelState.isPaused ? qsTr("继续") : qsTr("暂停")
                                        font.pixelSize: 13
                                        color: "#FFFFFF"
                                    }
                                }
                                MouseArea {
                                    id: pauseMouse
                                    visible: !channelState.isPaused
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: if (root.host) root.host.pauseActiveChannel()
                                }
                                MouseArea {
                                    id: resumeMouse
                                    visible: channelState.isPaused
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: if (root.host) root.host.resumeActiveChannel()
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 36
                                radius: 8
                                color: stopMouse.containsMouse ? "#D93636" : RmDialogTheme.dangerColor
                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    SVG { width: 14; height: 14; iconName: "square"; iconColor: "#FFFFFF" }
                                    Label { text: qsTr("终止"); font.pixelSize: 13; color: "#FFFFFF" }
                                }
                                MouseArea {
                                    id: stopMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: if (root.host) root.host.openStopConfirmDialog()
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

                // ── 中间：参数面板 ──
                Rectangle {
                    Layout.preferredWidth: root.host && root.host.paramPanelOpen ? 256 : 32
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
                                visible: root.host && root.host.paramPanelOpen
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
                                    iconName: root.host && root.host.paramPanelOpen ? "chevronLeft" : "chevronRight"
                                    iconColor: RmDialogTheme.mutedColor
                                }
                                MouseArea {
                                    id: foldMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (root.host)
                                            root.host.paramPanelOpen = !root.host.paramPanelOpen
                                    }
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
                            visible: root.host && root.host.paramPanelOpen
                            step: root.host ? root.host.selectedStep : null
                        }
                    }

                    Rectangle { anchors.top: parent.top; anchors.right: parent.right; width: 1; height: parent.height; color: RmDialogTheme.borderColor }
                }

                // ── 右侧：在线绘图区（对齐 OnlinePlot.tsx）──
                RmOnlinePlot {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumWidth: 0
                    host: root.host
                    channelState: root.channelState
                    currentStepIndex: root.currentStepIndex
                }
}
