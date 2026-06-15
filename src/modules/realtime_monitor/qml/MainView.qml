import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.RealtimeMonitor 1.0
import Ms.ExperimentsSeq 1.0

Item {
    id: root

    signal backRequested()
    signal goToSequenceRequested(int channelId)

    readonly property color fgColor: "#1D2129"
    readonly property color mutedColor: "#86909C"
    readonly property color borderColor: "#E8E8E8"
    readonly property color cardBg: "#FFFFFF"
    readonly property color successColor: "#00B42A"
    readonly property color warningColor: "#FF7D00"
    readonly property color dangerColor: "#F53F3F"

    property var channels: RealtimeMonitorStore.monitorChannels
    property int activeChannel: RealtimeMonitorStore.activeChannel
    readonly property var channelState: root.channelById(root.activeChannel)
    property var selectedStep: null
    property var chartData: []
    property bool paramPanelOpen: true
    property bool showChartSettings: false
    property var equipmentConn: null
    property bool useDemoData: false

    readonly property bool isActive: {
        if (!channelState)
            return false
        return channelState.isRunning === true || channelState.isError === true
    }
    readonly property var chartSettings: RealtimeMonitorStore.chartSettings
    readonly property int chartHeight: Math.round(260 * Number(chartSettings.zoom || 1))

    property int _mockTick: 0

    function channelById(id) {
        for (var i = 0; i < channels.length; ++i) {
            if (Number(channels[i].channelId) === id)
                return channels[i]
        }
        return ({ channelId: id, sequenceName: "", steps: [], currentStepIndex: 0,
                  isRunning: false, isPaused: false, isError: false, errorMsg: "" })
    }

    function syncSelectedStep() {
        var ch = channelState
        if ((ch.isRunning || ch.isError) && ch.steps && ch.steps.length) {
            var idx = Number(ch.currentStepIndex || 0)
            selectedStep = ch.steps[Math.min(idx, ch.steps.length - 1)]
        } else {
            selectedStep = null
        }
    }

    function mockPoint() {
        var t = _mockTick++
        return {
            t: t,
            current: Number((Math.sin(t * 0.25) * 60 + (Math.random() - 0.5) * 10).toFixed(3)),
            voltage: Number((Math.cos(t * 0.12) * 0.35 + (Math.random() - 0.5) * 0.04).toFixed(4))
        }
    }

    function initChartData() {
        var pts = []
        for (var i = 0; i < 40; ++i)
            pts.push(mockPoint())
        chartData = pts
    }

    function findObjectByName(rootObj, wantedName) {
        if (!rootObj) return null
        if (rootObj.objectName === wantedName) return rootObj
        var children = rootObj.children || []
        for (var i = 0; i < children.length; ++i) {
            var found = findObjectByName(children[i], wantedName)
            if (found) return found
        }
        return null
    }

    function resolveEquipmentConn() {
        if (equipmentConn) return equipmentConn
        var hostRoot = ApplicationWindow.window ? ApplicationWindow.window.contentItem : null
        equipmentConn = findObjectByName(hostRoot, "globalEquipmentConn")
        return equipmentConn
    }

    function dispatchWorkstationPause() {
        var conn = resolveEquipmentConn()
        if (conn && conn.workstationPause) conn.workstationPause(5000)
    }

    function dispatchWorkstationStart() {
        var conn = resolveEquipmentConn()
        if (conn && conn.workstationStart) conn.workstationStart(5000)
    }

    function dispatchWorkstationStop() {
        var conn = resolveEquipmentConn()
        if (conn && conn.workstationStop) conn.workstationStop(5000)
    }

    function refreshMonitorChannels() {
        var raw = ExperimentSequenceStore.allMonitorChannels()
        var hasRunning = false
        for (var i = 0; i < raw.length; ++i) {
            if (raw[i].isRunning === true) {
                hasRunning = true
                break
            }
        }
        if (hasRunning) {
            useDemoData = false
            RealtimeMonitorStore.setMonitorChannels(raw)
            return
        }
        if (!useDemoData)
            RealtimeMonitorStore.setMonitorChannels(raw)
    }

    function pauseActiveChannel() {
        root.dispatchWorkstationPause()
        ExperimentSequenceStore.pauseChannel(root.activeChannel)
        RealtimeMonitorStore.addLog(root.activeChannel, qsTr("序列已暂停"))
    }

    function resumeActiveChannel() {
        root.dispatchWorkstationStart()
        ExperimentSequenceStore.resumeChannel(root.activeChannel)
        RealtimeMonitorStore.addLog(root.activeChannel, qsTr("序列已恢复运行"))
    }

    function stopActiveChannel() {
        root.dispatchWorkstationStop()
        ExperimentSequenceStore.stopChannel(root.activeChannel)
        RealtimeMonitorStore.addLog(root.activeChannel, qsTr("序列已终止"))
        root.selectedStep = null
    }

    function onChannelSwitched() {
        root.syncSelectedStep()
        root.initChartData()
        root.showChartSettings = false
    }

    Connections {
        target: RealtimeMonitorStore
        function onMonitorDataChanged() { root.syncSelectedStep() }
        function onActiveChannelChanged() { root.onChannelSwitched() }
    }

    Connections {
        target: ExperimentSequenceStore
        function onMonitorDataChanged() { root.refreshMonitorChannels(); root.syncSelectedStep() }
        function onRunningSequencesChanged() { root.refreshMonitorChannels() }
        function onChannelDataChanged() { root.refreshMonitorChannels() }
    }

    Timer {
        id: chartTimer
        interval: 600
        repeat: true
        running: root.isActive && channelState.isPaused !== true
        onTriggered: {
            var pts = root.chartData.slice()
            pts.push(root.mockPoint())
            if (pts.length > 120)
                pts = pts.slice(pts.length - 120)
            root.chartData = pts
        }
    }

    Component.onCompleted: {
        initChartData()
        if (ExperimentSequenceStore.runningSequences.length > 0) {
            refreshMonitorChannels()
        } else {
            RealtimeMonitorStore.seedDemoLogs()
            useDemoData = true
        }
        syncSelectedStep()
        var hostRoot = ApplicationWindow.window ? ApplicationWindow.window.contentItem : null
        equipmentConn = findObjectByName(hostRoot, "globalEquipmentConn")
    }

    onChannelStateChanged: syncSelectedStep()

    ColumnLayout {
        anchors.fill: parent
        spacing: 0
        clip: true

        // ── 通道 Tab ──
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 52
            Layout.maximumHeight: 52
            color: cardBg

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 0

                Rectangle {
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 32
                    radius: 8
                    color: backMouse.containsMouse ? "#F5F5F5" : "transparent"
                    SVG { anchors.centerIn: parent; width: 16; height: 16; iconName: "chevronLeft"; iconColor: mutedColor }
                    MouseArea {
                        id: backMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.backRequested()
                    }
                }

                Label {
                    text: qsTr("实时监控")
                    font.pixelSize: 15
                    font.weight: Font.Medium
                    color: fgColor
                    Layout.leftMargin: 8
                    Layout.rightMargin: 16
                }

                Row {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 52
                    spacing: 0
                    clip: true

                    Repeater {
                        model: root.channels
                        delegate: Rectangle {
                            required property var modelData
                            required property int index

                            height: 52
                            width: tabRow.implicitWidth + 32
                            color: "transparent"

                            Row {
                                id: tabRow
                                anchors.centerIn: parent
                                spacing: 8

                                Label {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: qsTr("通道 %1").arg(Number(modelData.channelId) + 1)
                                    font.pixelSize: 13
                                    color: root.activeChannel === Number(modelData.channelId)
                                           ? Theme.inesaPrimaryBlue : mutedColor
                                    font.weight: root.activeChannel === Number(modelData.channelId) ? Font.Medium : Font.Normal
                                }

                                SVG {
                                    visible: modelData.isError === true
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 12; height: 12
                                    iconName: "alert"
                                    iconColor: dangerColor
                                }

                                Rectangle {
                                    visible: !modelData.isError && modelData.isRunning && !modelData.isPaused
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 6; height: 6; radius: 3
                                    color: successColor
                                    SequentialAnimation on opacity {
                                        running: visible
                                        loops: Animation.Infinite
                                        NumberAnimation { to: 0.35; duration: 700 }
                                        NumberAnimation { to: 1.0; duration: 700 }
                                    }
                                }

                                Rectangle {
                                    visible: !modelData.isError && modelData.isRunning && modelData.isPaused
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 6; height: 6; radius: 3
                                    color: warningColor
                                }

                                Rectangle {
                                    visible: !modelData.isError && !modelData.isRunning
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 6; height: 6; radius: 3
                                    color: "#4D86909C"
                                }
                            }

                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: 2
                                radius: 1
                                color: root.activeChannel === Number(modelData.channelId) ? Theme.inesaPrimaryBlue : "transparent"
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: RealtimeMonitorStore.activeChannel = Number(modelData.channelId)
                            }
                        }
                    }
                }
            }

            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: borderColor }
        }

        // ── 主体 ──
        StackLayout {
            id: mainBodyStack
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0
            currentIndex: root.isActive ? 1 : 0

            onCurrentIndexChanged: {
                if (currentIndex === 0)
                    root.selectedStep = null
            }

            // 空状态
            Item {
                ColumnLayout {
                    anchors.centerIn: parent
                    width: Math.min(parent.width - 48, 360)
                    spacing: 16

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        width: 64; height: 64; radius: 32
                        color: "#66F5F5F5"
                        SVG { anchors.centerIn: parent; width: 32; height: 32; iconName: "activity"; iconColor: mutedColor; opacity: 0.4 }
                    }

                    Label {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: qsTr("当前通道 %1 暂无运行实验序列").arg(root.activeChannel + 1)
                        font.pixelSize: 16
                        font.weight: Font.Medium
                        color: fgColor
                        wrapMode: Text.WordWrap
                    }

                    Label {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: qsTr("该通道当前没有正在执行的实验序列，可通过以下方式快速开始")
                        font.pixelSize: 14
                        color: mutedColor
                        wrapMode: Text.WordWrap
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 44
                        Layout.topMargin: 8
                        radius: 8
                        color: newSeqMouse.containsMouse ? "#1A5A93" : Theme.inesaPrimaryBlue
                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 8
                            SVG { width: 16; height: 16; iconName: "plus"; iconColor: "#FFFFFF" }
                            Label { text: qsTr("新建实验序列"); font.pixelSize: 14; color: "#FFFFFF" }
                        }
                        MouseArea {
                            id: newSeqMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.goToSequenceRequested(root.activeChannel)
                        }
                    }
                }
            }

            // 运行中布局
            RowLayout {
                spacing: 0
                clip: true

                // 左侧步骤列表
                Rectangle {
                    Layout.preferredWidth: 256
                    Layout.fillHeight: true
                    color: cardBg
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
                                        iconColor: dangerColor
                                    }
                                    Rectangle {
                                        visible: !channelState.isError && channelState.isPaused
                                        width: 8; height: 8; radius: 4
                                        color: warningColor
                                    }
                                    Rectangle {
                                        visible: !channelState.isError && !channelState.isPaused && channelState.isRunning
                                        width: 8; height: 8; radius: 4
                                        color: successColor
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
                                        color: fgColor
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
                                    color: channelState.isError ? dangerColor : mutedColor
                                }

                                Label {
                                    visible: channelState.isError === true
                                    width: parent.width
                                    text: String(channelState.errorMsg || "")
                                    font.pixelSize: 11
                                    color: dangerColor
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
                                        color: channelState.isError ? dangerColor : (channelState.isPaused ? warningColor : successColor)
                                        Behavior on width { NumberAnimation { duration: 700 } }
                                    }
                                }
                            }

                            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: borderColor }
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
                                        selected: root.selectedStep && root.selectedStep.id === modelData.id
                                        isCurrent: index === Number(channelState.currentStepIndex)
                                        isDone: index < Number(channelState.currentStepIndex)
                                        onClicked: root.selectedStep = modelData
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
                                visible: channelState.isRunning && !channelState.isError
                                Layout.fillWidth: true
                                Layout.preferredHeight: 36
                                radius: 8
                                color: channelState.isPaused
                                       ? (resumeMouse.containsMouse ? "#009A00" : successColor)
                                       : (pauseMouse.containsMouse ? "#E69900" : warningColor)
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
                                    onClicked: root.pauseActiveChannel()
                                }
                                MouseArea {
                                    id: resumeMouse
                                    visible: channelState.isPaused
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: root.resumeActiveChannel()
                                }
                            }

                            Rectangle {
                                visible: channelState.isRunning && !channelState.isError
                                Layout.fillWidth: true
                                Layout.preferredHeight: 36
                                radius: 8
                                color: stopMouse.containsMouse ? "#D93636" : dangerColor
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
                                    onClicked: stopConfirmDialog.open()
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 1
                            color: borderColor
                        }
                    }

                    Rectangle { anchors.top: parent.top; anchors.right: parent.right; width: 1; height: parent.height; color: borderColor }
                }

                // 参数面板
                Rectangle {
                    Layout.preferredWidth: paramPanelOpen ? 224 : 32
                    Layout.fillHeight: true
                    color: cardBg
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
                                visible: paramPanelOpen
                                Layout.leftMargin: 16
                                text: qsTr("步骤参数")
                                font.pixelSize: 13
                                font.weight: Font.Medium
                                color: fgColor
                            }

                            Item { Layout.fillWidth: true }

                            Rectangle {
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 44
                                color: foldMouse.containsMouse ? "#F5F5F5" : "transparent"
                                SVG {
                                    anchors.centerIn: parent
                                    width: 16; height: 16
                                    iconName: paramPanelOpen ? "chevronLeft" : "chevronRight"
                                    iconColor: mutedColor
                                }
                                MouseArea {
                                    id: foldMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: paramPanelOpen = !paramPanelOpen
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 1
                            color: borderColor
                        }

                        RmParamPanel {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumHeight: 0
                            visible: paramPanelOpen
                            step: root.selectedStep
                        }
                    }

                    Rectangle { anchors.top: parent.top; anchors.right: parent.right; width: 1; height: parent.height; color: borderColor }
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
                        color: cardBg

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 16
                            anchors.rightMargin: 16
                            spacing: 8

                            SVG { width: 16; height: 16; iconName: "activity"; iconColor: Theme.inesaPrimaryBlue }
                            Label { text: qsTr("实时采样"); font.pixelSize: 13; font.weight: Font.Medium; color: fgColor }

                            Rectangle {
                                visible: !channelState.isPaused && channelState.isRunning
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
                                    color: successColor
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
                                    border.color: borderColor
                                    color: chartSetMouse.containsMouse ? "#F5F5F5" : "#FFFFFF"
                                    RowLayout {
                                        anchors.centerIn: parent
                                        anchors.margins: 12
                                        spacing: 6
                                        SVG { width: 14; height: 14; iconName: "settings"; iconColor: fgColor }
                                        Label { text: qsTr("图形设置"); font.pixelSize: 12; color: fgColor }
                                    }
                                    MouseArea {
                                        id: chartSetMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: showChartSettings = !showChartSettings
                                    }
                                }

                                RmChartSettingsPanel {
                                    visible: root.showChartSettings
                                    anchors.top: parent.bottom
                                    anchors.right: parent.right
                                    anchors.topMargin: 8
                                    z: 30
                                    settings: root.chartSettings
                                    onSettingsPatched: function(patch) { RealtimeMonitorStore.patchChartSettings(patch) }
                                    onCloseRequested: root.showChartSettings = false
                                }
                            }
                        }

                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: borderColor }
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
                            height: root.chartHeight + summaryRow.implicitHeight + 40

                            RmLineChart {
                                id: lineChart
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.topMargin: 16
                                anchors.leftMargin: 16
                                anchors.rightMargin: 16
                                height: root.chartHeight
                                dataPoints: root.chartData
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
                                    Rectangle { width: 10; height: 10; radius: 5; color: "#165DFF" }
                                    Label { text: qsTr("电流"); font.pixelSize: 11; color: mutedColor }
                                    Label {
                                        text: root.chartData.length
                                              ? Number(root.chartData[root.chartData.length - 1].current).toFixed(3) + " \u03BCA"
                                              : "--"
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        color: fgColor
                                    }
                                }

                                RowLayout {
                                    spacing: 8
                                    Rectangle { width: 10; height: 10; radius: 5; color: "#36CFC9" }
                                    Label { text: qsTr("电位"); font.pixelSize: 11; color: mutedColor }
                                    Label {
                                        text: root.chartData.length
                                              ? Number(root.chartData[root.chartData.length - 1].voltage).toFixed(3) + " V"
                                              : "--"
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        color: fgColor
                                    }
                                }

                                Label {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignRight
                                    text: root.chartData.length + qsTr(" 采样点")
                                    font.pixelSize: 10
                                    color: mutedColor
                                }
                            }
                        }
                    }
                }
            }
        }

        // ── 底部状态栏 ──
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            Layout.maximumHeight: 36
            color: channelState.isError ? "#0DF53F3F" : "#4DF5F5F5"
            border.width: channelState.isError ? 1 : 0
            border.color: "#4DF53F3F"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 8

                SVG {
                    width: 14; height: 14
                    iconName: channelState.isError ? "alert" : "info"
                    iconColor: channelState.isError ? dangerColor : Theme.inesaPrimaryBlue
                }

                Flickable {
                    id: logFlick
                    Layout.fillWidth: true
                    Layout.fillHeight: parent.height
                    clip: true
                    contentWidth: logRow.implicitWidth
                    contentHeight: height
                    boundsBehavior: Flickable.StopAtBounds

                    Row {
                        id: logRow
                        height: parent.height
                        spacing: 24
                        anchors.verticalCenter: parent.verticalCenter

                        Repeater {
                            model: RealtimeMonitorStore.channelLogs
                            delegate: Label {
                                required property var modelData
                                required property int index
                                text: String(modelData)
                                font.pixelSize: 11
                                color: index === (RealtimeMonitorStore.channelLogs.length - 1) ? fgColor : mutedColor
                            }
                        }

                        Label {
                            visible: !RealtimeMonitorStore.channelLogs || RealtimeMonitorStore.channelLogs.length === 0
                            text: qsTr("暂无消息")
                            font.pixelSize: 11
                            color: mutedColor
                        }
                    }

                    Component.onCompleted: contentX = contentWidth - width
                    onContentWidthChanged: contentX = contentWidth - width
                }
            }

            Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: borderColor }
        }
    }

    Dialog {
        id: stopConfirmDialog
        anchors.centerIn: Overlay.overlay ? Overlay.overlay : parent
        modal: true
        title: qsTr("终止序列")
        standardButtons: Dialog.NoButton
        width: Math.min(420, (parent ? parent.width : 420) - 80)

        contentItem: ColumnLayout {
            spacing: 16
            Label {
                Layout.fillWidth: true
                text: qsTr("确认终止通道 %1 的实验序列？当前步骤数据将不被保存。").arg(root.activeChannel + 1)
                wrapMode: Text.WordWrap
                font.pixelSize: 14
                color: fgColor
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                Item { Layout.fillWidth: true }
                Button {
                    text: qsTr("取消")
                    onClicked: stopConfirmDialog.close()
                }
                Button {
                    text: qsTr("终止")
                    highlighted: true
                    onClicked: {
                        root.stopActiveChannel()
                        stopConfirmDialog.close()
                    }
                }
            }
        }
    }
}
