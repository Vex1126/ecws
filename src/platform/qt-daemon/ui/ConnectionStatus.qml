import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import QmlBenchtop 1.0

Window {
    id: root
    width: 1520
    height: 860
    minimumWidth: 1240
    minimumHeight: 720
    visible: true
    title: qsTr("进程管理")
    color: "#F3F5F8"

    property real alertThreshold: 80.0
    property int selectedIndex: -1
    property string pendingAction: ""
    property string pendingProcessName: ""
    property string pendingDisplayName: ""
    property string pendingDialogTitle: ""
    property string logProcessName: ""
    property bool logStreaming: false

    readonly property color cPanel: "#FFFFFF"
    readonly property color cBorder: "#DCE3EB"
    readonly property color cText: "#1F2A37"
    readonly property color cSubText: "#5C6B80"
    readonly property color cErr: "#EB3B3B"
    readonly property color cBrandBlue: "#206eb1"
    readonly property color cOpStop: "#EB3B3B"
    readonly property color cOpStart: "#1FA855"
    readonly property color cOpRestart: "#206eb1"
    readonly property color cOpLog: "#2C3E50"
    readonly property color cStoppedFg: "#6B7280"

    /// 进程表列 stretch 权重（表头与数据行共用，按比例分配横向空间）
    readonly property int ptWName: 20
    readonly property int ptWStatus: 12
    readonly property int ptWPid: 7
    readonly property int ptWCpu: 7
    readonly property int ptWMem: 9
    readonly property int ptWUptime: 11
    readonly property int ptWOps: 34

    /// 为垂直滚动条预留宽度（与多数控件主题下 ScrollBar 宽度接近），表头与 ListView 同步收窄避免列错位
    readonly property int processListScrollReserve: 14

    onClosing: function(close) {
        if (typeof supervisor !== "undefined" && supervisor && supervisor.isShuttingDown && supervisor.isShuttingDown()) {
            close.accepted = true
        } else {
            close.accepted = false
            root.visible = false
        }
    }

    function isDaemon(name) {
        return connectionStatusModel && connectionStatusModel.isDaemonSelfProcess(name)
    }

    function stateCode(st) {
        if (st === "Connected")
            return "running"
        if (st === "Starting")
            return "starting"
        if (st === "Disconnected")
            return "stopped"
        return "error"
    }

    function stateLabel(st) {
        var code = stateCode(st)
        if (code === "running") return qsTr("运行中")
        if (code === "starting") return qsTr("启动中")
        if (code === "stopped") return qsTr("已停止")
        return qsTr("异常")
    }

    function stateBadgeBg(st) {
        var code = stateCode(st)
        if (code === "running") return "#DCF5E4"
        if (code === "starting") return "#FFF4D6"
        if (code === "stopped") return "#E8EDF3"
        return "#FDEAEA"
    }

    function stateBadgeFg(st) {
        var code = stateCode(st)
        if (code === "running") return "#16804A"
        if (code === "starting") return "#C27807"
        if (code === "stopped") return "#5C6B80"
        return "#C62828"
    }

    function stateBadgeGlyph(st) {
        var code = stateCode(st)
        if (code === "running") return "\u2713"
        if (code === "starting") return "\u23F0"
        if (code === "stopped") return "\u25FC"
        return "\u2715"
    }

    function metricCpuColor(v) {
        if (v >= alertThreshold)
            return cErr
        if (v >= 50)
            return "#E65100"
        return cText
    }

    function metricMemColor(v) {
        if (v >= 8192)
            return cErr
        if (v >= 4096)
            return "#E65100"
        return cText
    }

    function formatUptime(sec) {
        var s = Math.max(0, Math.floor(sec))
        var d = Math.floor(s / 86400)
        s -= d * 86400
        var h = Math.floor(s / 3600)
        s -= h * 3600
        var m = Math.floor(s / 60)
        var r = s - m * 60
        function z(v) { return (v < 10 ? "0" : "") + v }
        return (d > 0 ? d + "d " : "") + z(h) + ":" + z(m) + ":" + z(r)
    }

    function requestAction(action, name, displayName) {
        pendingAction = action
        pendingProcessName = name
        pendingDisplayName = displayName
        if (action === "stop") {
            pendingDialogTitle = qsTr("停止")
            confirmLabel.text = qsTr("确定停止进程「%1」？").arg(displayName)
        } else if (action === "restart") {
            pendingDialogTitle = qsTr("重启")
            confirmLabel.text = qsTr("确定重启进程「%1」？").arg(displayName)
        } else if (action === "batch-stop") {
            pendingDialogTitle = qsTr("一键停止")
            confirmLabel.text = qsTr("确定一键停止全部业务进程？")
        } else if (action === "batch-restart") {
            pendingDialogTitle = qsTr("一键重启")
            confirmLabel.text = qsTr("确定一键重启全部业务进程？")
        } else if (action === "shutdown-all") {
            pendingDialogTitle = qsTr("全部关闭")
            confirmLabel.text = qsTr("确定全部关闭？将停止所有进程，并退出守护主程序。")
        } else {
            pendingDialogTitle = qsTr("确认")
        }
        confirmDialog.open()
    }

    function doStart(name) {
        if (typeof supervisor !== "undefined" && supervisor && supervisor.startProcessByName)
            supervisor.startProcessByName(name)
    }

    function doStop(name) {
        if (typeof supervisor !== "undefined" && supervisor && supervisor.stopProcessByName)
            supervisor.stopProcessByName(name)
    }

    function doRestart(name) {
        if (typeof supervisor !== "undefined" && supervisor && supervisor.restartProcessByName)
            supervisor.restartProcessByName(name)
    }

    function doBatchStop() {
        if (!connectionModel) return
        for (var i = 0; i < connectionModel.itemCount(); i++) {
            var p = connectionModel.itemAt(i).name
            if (!isDaemon(p))
                doStop(p)
        }
    }

    function doBatchRestart() {
        if (!connectionModel) return
        for (var i = 0; i < connectionModel.itemCount(); i++) {
            var p = connectionModel.itemAt(i).name
            if (!isDaemon(p))
                doRestart(p)
        }
    }

    function doShutdownAll() {
        if (typeof supervisor !== "undefined" && supervisor && supervisor.shutdownAllProcesses)
            supervisor.shutdownAllProcesses()
    }

    function reverseLogLines(text) {
        if (!text || text.length === 0)
            return text
        var lines = text.split("\n")
        if (lines.length > 0 && lines[lines.length - 1] === "")
            lines.pop()
        lines.reverse()
        return lines.join("\n")
    }

    function startProcessLog(processName) {
        if (!processName || processName.length === 0)
            return
        logProcessName = processName
        logStreaming = true
        logTextArea.text = qsTr("正在加载 %1 的实时日志...").arg(processName)
        // 立即拉取一次，先展示已有日志，再由计时器轮询增量
        if (typeof supervisor !== "undefined" && supervisor && supervisor.pollProcessLog)
            logTextArea.text = reverseLogLines(supervisor.pollProcessLog(processName))
    }

    function stopProcessLog() {
        logStreaming = false
        logProcessName = ""
    }

    component OpActionButton: FigmaButton {
        id: opBtn
        property string glyph: ""
        property color tint: "#666666"

        implicitHeight: 30
        padding: 0
        topPadding: 0
        bottomPadding: 0
        leftPadding: 10
        rightPadding: 12
        font.pixelSize: 13

        background: Rectangle {
            implicitWidth: opLayout.implicitWidth + opBtn.leftPadding + opBtn.rightPadding
            implicitHeight: opBtn.implicitHeight
            radius: 4
            color: !opBtn.enabled ? "#B0B8C4"
                  : (opBtn.pressed ? Qt.darker(opBtn.tint, 1.14)
                     : (opBtn.hovered ? Qt.lighter(opBtn.tint, 1.08) : opBtn.tint))
        }

        contentItem: RowLayout {
            id: opLayout
            spacing: 5
            Text {
                visible: opBtn.glyph.length > 0
                text: opBtn.glyph
                color: "white"
                font.pixelSize: 11
                font.bold: true
                Layout.alignment: Qt.AlignVCenter
            }
            Label {
                text: opBtn.text
                color: "white"
                font.pixelSize: 13
                verticalAlignment: Text.AlignVCenter
                Layout.alignment: Qt.AlignVCenter
            }
        }
    }

    component ToolbarOutlineButton: FigmaButton {
        id: tbb
        property color accent: root.cBrandBlue
        property string glyph: ""

        implicitHeight: 38
        leftPadding: glyph.length > 0 ? 12 : 16
        rightPadding: 16
        font.pixelSize: 16

        background: Rectangle {
            implicitWidth: tbbBar.implicitWidth + tbb.leftPadding + tbb.rightPadding
            implicitHeight: 38
            radius: 4
            color: tbb.pressed ? Qt.rgba(0, 0, 0, 0.06) : (tbb.hovered ? "#F8FAFC" : "#FFFFFF")
            border.width: 1
            border.color: tbb.accent
        }
        contentItem: RowLayout {
            id: tbbBar
            spacing: 6
            Text {
                visible: tbb.glyph.length > 0
                text: tbb.glyph
                color: tbb.accent
                font.pixelSize: 14
                font.bold: true
                font.family: "Segoe UI Symbol, Segoe UI, Consolas, sans-serif"
                Layout.alignment: Qt.AlignVCenter
            }
            Text {
                text: tbb.text
                font: tbb.font
                color: tbb.accent
                verticalAlignment: Text.AlignVCenter
                Layout.alignment: Qt.AlignVCenter
            }
        }
    }

    component ToolbarPrimaryButton: FigmaButton {
        id: tbp
        property string glyph: ""

        implicitHeight: 38
        leftPadding: glyph.length > 0 ? 12 : 16
        rightPadding: 16
        font.pixelSize: 16

        background: Rectangle {
            implicitWidth: tbpBar.implicitWidth + tbp.leftPadding + tbp.rightPadding
            implicitHeight: 38
            radius: 4
            color: tbp.pressed ? Qt.darker(root.cBrandBlue, 1.15) : (tbp.hovered ? "#2B7EC4" : root.cBrandBlue)
        }
        contentItem: RowLayout {
            id: tbpBar
            spacing: 6
            Text {
                visible: tbp.glyph.length > 0
                text: tbp.glyph
                color: "white"
                font.pixelSize: 14
                font.bold: true
                font.family: "Segoe UI Symbol, Segoe UI, Consolas, sans-serif"
                Layout.alignment: Qt.AlignVCenter
            }
            Text {
                text: tbp.text
                font: tbp.font
                color: "white"
                verticalAlignment: Text.AlignVCenter
                Layout.alignment: Qt.AlignVCenter
            }
        }
    }

    Dialog {
        id: confirmDialog
        modal: true
        standardButtons: Dialog.NoButton
        closePolicy: Popup.CloseOnEscape
        padding: 0
        x: Math.round((root.width - width) / 2)
        y: Math.round((root.height - height) / 2)
        width: Math.min(420, root.width - 80)
        title: pendingDialogTitle.length > 0 ? pendingDialogTitle : qsTr("确认")

        background: Rectangle {
            color: cPanel
            radius: 10
            border.width: 1
            border.color: cBorder
        }

        contentItem: Label {
            id: confirmLabel
            leftPadding: 22
            rightPadding: 22
            topPadding: 8
            bottomPadding: 6
            width: Math.max(0, confirmDialog.width - leftPadding - rightPadding)
            wrapMode: Text.WordWrap
            color: root.cText
            font.pixelSize: 14
        }

        /// 与常见确认弹框一致：顶部分割线 + 操作区右对齐；Esc 关闭（reject）
        footer: Item {
            implicitWidth: confirmDialog.width
            implicitHeight: 72

            Rectangle {
                width: parent.width
                height: 1
                color: "#E8EDF3"
            }
            RowLayout {
                id: actionRow
                anchors.right: parent.right
                anchors.rightMargin: 18
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 14
                anchors.top: parent.top
                anchors.topMargin: 14
                spacing: 12
                ToolbarOutlineButton {
                    accent: "#6B7280"
                    glyph: ""
                    text: qsTr("取消")
                    onClicked: confirmDialog.reject()
                }
                ToolbarPrimaryButton {
                    glyph: ""
                    text: qsTr("确定")
                    onClicked: confirmDialog.accept()
                }
            }
        }
        onAccepted: {
            if (pendingAction === "stop") doStop(pendingProcessName)
            else if (pendingAction === "restart") doRestart(pendingProcessName)
            else if (pendingAction === "batch-stop") doBatchStop()
            else if (pendingAction === "batch-restart") doBatchRestart()
            else if (pendingAction === "shutdown-all") doShutdownAll()
            pendingAction = ""
            pendingProcessName = ""
            pendingDisplayName = ""
            pendingDialogTitle = ""
        }
        onRejected: {
            pendingAction = ""
            pendingProcessName = ""
            pendingDisplayName = ""
            pendingDialogTitle = ""
        }
    }

    FileDialog {
        id: exportDialog
        title: qsTr("导出进程状态")
        fileMode: FileDialog.SaveFile
        defaultSuffix: "csv"
        nameFilters: [qsTr("Excel CSV (*.csv)"), qsTr("所有文件 (*)")]
        onAccepted: {
            var p = exportDialog.selectedFile.toString()
            if (p.indexOf("file:///") === 0) {
                p = p.replace(/^(file:\/\/\/)/, "")
                if (Qt.platform.os === "windows" && p.length > 0 && p.charAt(0) === "/")
                    p = p.substring(1)
            }
            if (connectionModel && connectionModel.exportToCsv)
                connectionModel.exportToCsv(p)
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 12

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 92
                radius: 8
                color: cPanel
                border.width: 1
                border.color: cBorder

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 16

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Text {
                            text: qsTr("进程管理")
                            font.pixelSize: 20
                            font.bold: true
                            color: "#206eb1"
                        }
                        Text {
                            text: qsTr("实时刷新中")
                            font.pixelSize: 14
                            color: cSubText
                        }
                    }

                    RowLayout {
                        spacing: 8
                        ToolbarOutlineButton {
                            accent: root.cOpStop
                            glyph: "\u25FC"
                            text: qsTr("一键停止")
                            onClicked: requestAction("batch-stop", "", "")
                        }
                        ToolbarPrimaryButton {
                            glyph: "\u21BB"
                            text: qsTr("一键重启")
                            onClicked: requestAction("batch-restart", "", "")
                        }
                        ToolbarOutlineButton {
                            accent: "#6B7280"
                            glyph: "\u2716"
                            text: qsTr("全部关闭")
                            onClicked: requestAction("shutdown-all", "", "")
                        }
                        ToolbarOutlineButton {
                            accent: root.cBrandBlue
                            glyph: "\u2B73"
                            text: qsTr("导出 Excel")
                            onClicked: exportDialog.open()
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 8
                color: cPanel
                border.width: 1
                border.color: cBorder

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: qsTr("进程列表"); font.pixelSize: 16; font.bold: true; color: cBrandBlue }
                        Item { Layout.fillWidth: true }
                    }

                    Item {
                        id: processTableHost
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        /// 表头与 ListView 共用同一宽度，避免 ColumnLayout 分配与 ListView 视口不一致导致列错位
                        readonly property real rowInnerW: width - root.processListScrollReserve
                        /// 列宽采用单一来源计算，表头与数据行完全复用，避免 RowLayout 在两处不同压缩策略导致错位
                        readonly property real rowContentW: Math.max(300, rowInnerW - 20 - 8 * 6)
                        readonly property real colNameW: rowContentW * root.ptWName / 100
                        readonly property real colStatusW: rowContentW * root.ptWStatus / 100
                        readonly property real colPidW: rowContentW * root.ptWPid / 100
                        readonly property real colCpuW: rowContentW * root.ptWCpu / 100
                        readonly property real colMemW: rowContentW * root.ptWMem / 100
                        readonly property real colUptimeW: rowContentW * root.ptWUptime / 100
                        readonly property real colOpsW: rowContentW * root.ptWOps / 100

                        Rectangle {
                            id: processTableHeaderRect
                            anchors.left: parent.left
                            anchors.top: parent.top
                            width: processTableHost.rowInnerW
                            height: 40
                            color: "#EEF2F6"
                            border.width: 1
                            border.color: cBorder
                            radius: 4
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 8
                                Text {
                                    text: qsTr("进程名称")
                                    font.pixelSize: 14
                                    color: cSubText
                                    elide: Text.ElideRight
                                    verticalAlignment: Text.AlignVCenter
                                    Layout.preferredWidth: processTableHost.colNameW
                                    Layout.minimumWidth: processTableHost.colNameW
                                    Layout.maximumWidth: processTableHost.colNameW
                                }
                                Item {
                                    Layout.preferredWidth: processTableHost.colStatusW
                                    Layout.minimumWidth: processTableHost.colStatusW
                                    Layout.maximumWidth: processTableHost.colStatusW
                                    Text {
                                        anchors.fill: parent
                                        text: qsTr("状态")
                                        font.pixelSize: 14
                                        color: cSubText
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                                Item {
                                    Layout.preferredWidth: processTableHost.colPidW
                                    Layout.minimumWidth: processTableHost.colPidW
                                    Layout.maximumWidth: processTableHost.colPidW
                                    Text {
                                        anchors.fill: parent
                                        text: "PID"
                                        font.pixelSize: 14
                                        color: cSubText
                                        horizontalAlignment: Text.AlignRight
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                                Item {
                                    Layout.preferredWidth: processTableHost.colCpuW
                                    Layout.minimumWidth: processTableHost.colCpuW
                                    Layout.maximumWidth: processTableHost.colCpuW
                                    Text {
                                        anchors.fill: parent
                                        text: "CPU%"
                                        font.pixelSize: 14
                                        color: cSubText
                                        horizontalAlignment: Text.AlignRight
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                                Item {
                                    Layout.preferredWidth: processTableHost.colMemW
                                    Layout.minimumWidth: processTableHost.colMemW
                                    Layout.maximumWidth: processTableHost.colMemW
                                    Text {
                                        anchors.fill: parent
                                        text: qsTr("内存(MB)")
                                        font.pixelSize: 14
                                        color: cSubText
                                        horizontalAlignment: Text.AlignRight
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                                Item {
                                    Layout.preferredWidth: processTableHost.colUptimeW
                                    Layout.minimumWidth: processTableHost.colUptimeW
                                    Layout.maximumWidth: processTableHost.colUptimeW
                                    Text {
                                        anchors.fill: parent
                                        text: qsTr("运行时长")
                                        font.pixelSize: 14
                                        color: cSubText
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                                Item {
                                    Layout.preferredWidth: processTableHost.colOpsW
                                    Layout.minimumWidth: processTableHost.colOpsW
                                    Layout.maximumWidth: processTableHost.colOpsW
                                    Text {
                                        anchors.fill: parent
                                        text: qsTr("操作")
                                        font.pixelSize: 14
                                        color: cSubText
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                            }
                        }

                        ListView {
                            id: processList
                            anchors.left: parent.left
                            anchors.top: processTableHeaderRect.bottom
                            anchors.topMargin: 8
                            anchors.bottom: parent.bottom
                            width: processTableHost.rowInnerW
                            clip: true
                            spacing: 4
                            model: connectionModel || null

                            delegate: Rectangle {
                            required property int index
                            required property string name
                            required property string status
                            required property int pid
                            required property real cpuUsage
                            required property real memoryUsageMB
                            required property int runtimeSec
                            required property bool uiVisible

                            width: processList.width
                            height: 56
                            radius: 6
                            color: index === root.selectedIndex ? "#E8F3FB" : "#FFFFFF"
                            border.width: 1
                            border.color: cBorder

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 8

                                Text {
                                    text: name
                                    font.pixelSize: 14
                                    color: cBrandBlue
                                    font.bold: true
                                    elide: Text.ElideRight
                                    verticalAlignment: Text.AlignVCenter
                                    Layout.preferredWidth: processTableHost.colNameW
                                    Layout.minimumWidth: processTableHost.colNameW
                                    Layout.maximumWidth: processTableHost.colNameW
                                }
                                Item {
                                    Layout.preferredWidth: processTableHost.colStatusW
                                    Layout.minimumWidth: processTableHost.colStatusW
                                    Layout.maximumWidth: processTableHost.colStatusW
                                    Layout.alignment: Qt.AlignVCenter
                                    implicitHeight: 28
                                    Rectangle {
                                        id: statusPill
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        anchors.verticalCenter: parent.verticalCenter
                                        implicitWidth: statusPillRow.implicitWidth + 18
                                        implicitHeight: 28
                                        radius: implicitHeight / 2
                                        color: stateBadgeBg(status)
                                        RowLayout {
                                            id: statusPillRow
                                            anchors.centerIn: parent
                                            spacing: 5
                                            Text {
                                                text: stateBadgeGlyph(status)
                                                color: stateBadgeFg(status)
                                                font.pixelSize: 12
                                                font.bold: true
                                                Layout.alignment: Qt.AlignVCenter
                                            }
                                            Text {
                                                text: stateLabel(status)
                                                color: stateBadgeFg(status)
                                                font.pixelSize: 13
                                                Layout.alignment: Qt.AlignVCenter
                                            }
                                        }
                                    }
                                }
                                Item {
                                    Layout.preferredWidth: processTableHost.colPidW
                                    Layout.minimumWidth: processTableHost.colPidW
                                    Layout.maximumWidth: processTableHost.colPidW
                                    Text {
                                        anchors.fill: parent
                                        text: pid > 0 ? String(pid) : "-"
                                        font.pixelSize: 14
                                        color: cText
                                        horizontalAlignment: Text.AlignRight
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                                Item {
                                    Layout.preferredWidth: processTableHost.colCpuW
                                    Layout.minimumWidth: processTableHost.colCpuW
                                    Layout.maximumWidth: processTableHost.colCpuW
                                    Text {
                                        anchors.fill: parent
                                        text: cpuUsage.toFixed(2)
                                        font.pixelSize: 14
                                        color: metricCpuColor(cpuUsage)
                                        horizontalAlignment: Text.AlignRight
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                                Item {
                                    Layout.preferredWidth: processTableHost.colMemW
                                    Layout.minimumWidth: processTableHost.colMemW
                                    Layout.maximumWidth: processTableHost.colMemW
                                    Text {
                                        anchors.fill: parent
                                        text: memoryUsageMB.toFixed(2)
                                        font.pixelSize: 14
                                        color: metricMemColor(memoryUsageMB)
                                        horizontalAlignment: Text.AlignRight
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                                Item {
                                    Layout.preferredWidth: processTableHost.colUptimeW
                                    Layout.minimumWidth: processTableHost.colUptimeW
                                    Layout.maximumWidth: processTableHost.colUptimeW
                                    Text {
                                        anchors.fill: parent
                                        text: formatUptime(runtimeSec)
                                        font.pixelSize: 14
                                        color: cText
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                                RowLayout {
                                    id: opsToolRow
                                    spacing: 6
                                    Layout.preferredWidth: processTableHost.colOpsW
                                    Layout.minimumWidth: processTableHost.colOpsW
                                    Layout.maximumWidth: processTableHost.colOpsW
                                    Layout.alignment: Qt.AlignHCenter
                                    OpActionButton {
                                        text: stateCode(status) === "stopped" ? qsTr("启动") : qsTr("停止")
                                        glyph: stateCode(status) === "stopped" ? "\u25B6" : "\u25FC"
                                        tint: stateCode(status) === "stopped" ? root.cOpStart : root.cOpStop
                                        enabled: !isDaemon(name)
                                        onClicked: {
                                            if (stateCode(status) === "stopped") doStart(name)
                                            else requestAction("stop", name, name)
                                        }
                                    }
                                    OpActionButton {
                                        text: qsTr("重启")
                                        glyph: "\u21BB"
                                        tint: root.cOpRestart
                                        enabled: !isDaemon(name)
                                        onClicked: requestAction("restart", name, name)
                                    }
                                    OpActionButton {
                                        text: qsTr("日志")
                                        glyph: "\u2261"
                                        tint: root.cOpLog
                                        onClicked: root.startProcessLog(name)
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                // 避免覆盖操作列：动态扣除操作列宽度与右边距
                                anchors.rightMargin: opsToolRow.width + 10
                                acceptedButtons: Qt.LeftButton
                                onClicked: root.selectedIndex = index
                            }
                        }
                    }
                }

                    // 下方：实时日志文本框（放在进程列表下方）
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 260
                        color: "#FFFFFF"
                        radius: 6
                        border.width: 1
                        border.color: cBorder

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                Label {
                                    text: qsTr("实时日志")
                                    color: cText
                                    font.pixelSize: 16
                                    font.bold: true
                                }
                                Item { Layout.fillWidth: true }
                                Label {
                                    text: logProcessName.length ? qsTr("进程：%1").arg(logProcessName) : qsTr("未选择")
                                    color: cSubText
                                    font.pixelSize: 12
                                    elide: Text.ElideRight
                                    horizontalAlignment: Text.AlignRight
                                }
                            }

                            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: cBorder }

                            ScrollView {
                                id: logScrollView
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                                TextArea {
                                    id: logTextArea
                                    width: logScrollView.availableWidth
                                    implicitHeight: contentHeight + topPadding + bottomPadding
                                    readOnly: true
                                    wrapMode: Text.WrapAnywhere
                                    selectByMouse: true
                                    placeholderText: qsTr("点击左侧进程列表中的「日志」按钮，开始显示对应进程实时日志。")
                                    font.family: "Consolas, monospace"
                                    font.pixelSize: 13
                                    color: cText
                                }
                            }

                            Timer {
                                id: logPollTimer
                                interval: 2000
                                repeat: true
                                running: root.logStreaming && root.logProcessName.length > 0
                                onTriggered: {
                                    if (typeof supervisor !== "undefined" && supervisor && supervisor.pollProcessLog)
                                        logTextArea.text = root.reverseLogLines(supervisor.pollProcessLog(root.logProcessName))
                                }
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.preferredWidth: 300
            Layout.fillHeight: true
            radius: 8
            color: "#F3F5F8"
            border.width: 1
            border.color: cBorder

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 420
                    Layout.maximumHeight: 420
                    Layout.alignment: Qt.AlignTop
                    radius: 12
                    color: "#EEF2F7"
                    border.width: 1
                    border.color: cBorder

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 4

                        Text {
                            text: qsTr("系统资源监控")
                            color: "#1F5EA8"
                            font.pixelSize: 18
                            font.bold: true
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 82
                            Layout.maximumHeight: 82
                            radius: 10
                            color: "#F6F8FB"
                            border.width: 1
                            border.color: "#E2E8F0"

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 6

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: qsTr("总CPU使用率")
                                        color: "#2A4A73"
                                        font.pixelSize: 16
                                        font.bold: true
                                    }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: (connectionModel ? connectionModel.totalCpuUsage.toFixed(1) : "0.0") + "%"
                                        color: (connectionModel && connectionModel.totalCpuUsage >= alertThreshold) ? cErr : "#E63B3B"
                                        font.pixelSize: 22
                                        font.bold: true
                                    }
                                }
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 10
                                    radius: 6
                                    color: "#D8DEE8"
                                    Rectangle {
                                        width: parent.width * (connectionModel ? Math.min(100, connectionModel.totalCpuUsage) : 0) / 100
                                        height: parent.height
                                        radius: parent.radius
                                        color: "#2A78C0"
                                    }
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 96
                            Layout.maximumHeight: 96
                            radius: 10
                            color: "#F6F8FB"
                            border.width: 1
                            border.color: "#E2E8F0"

                            ColumnLayout {
                                id: memUsageColumn
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 6
                                property real memRatio: connectionModel ? Math.min(100, connectionModel.totalMemoryUsageMB / 80.0) : 0

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: qsTr("总内存占用")
                                        color: "#2A4A73"
                                        font.pixelSize: 16
                                        font.bold: true
                                    }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: connectionModel ? (connectionModel.totalMemoryUsageMB / 1024.0).toFixed(2) + " GB" : "0.00 GB"
                                        color: "#4A5C78"
                                        font.pixelSize: 20
                                        font.bold: true
                                    }
                                }
                                Text {
                                    text: qsTr("总内存占比(估算): %1%").arg(memUsageColumn.memRatio.toFixed(2))
                                    color: "#6B7D99"
                                    font.pixelSize: 13
                                }
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 10
                                    radius: 6
                                    color: "#D8DEE8"
                                    Rectangle {
                                        width: parent.width * memUsageColumn.memRatio / 100
                                        height: parent.height
                                        radius: parent.radius
                                        color: "#1398B7"
                                    }
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 58
                            Layout.maximumHeight: 58
                            radius: 10
                            color: "#CFEFDB"
                            border.width: 1
                            border.color: "#B6E2C5"
                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 12
                                Text {
                                    text: qsTr("运行进程数")
                                    color: "#16804A"
                                    font.pixelSize: 16
                                    font.bold: true
                                }
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: connectionModel ? String(connectionModel.itemCount()) : "0"
                                    color: "#18A35C"
                                    font.pixelSize: 28
                                    font.bold: true
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 58
                            Layout.maximumHeight: 58
                            radius: 10
                            color: "#F4D8D8"
                            border.width: 1
                            border.color: "#E8BFBF"
                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 12
                                Text {
                                    text: qsTr("异常告警数")
                                    color: "#B03B3B"
                                    font.pixelSize: 16
                                    font.bold: true
                                }
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: {
                                        if (!connectionModel) return "0"
                                        var count = 0
                                        for (var i = 0; i < connectionModel.itemCount(); i++) {
                                            if (stateCode(connectionModel.itemAt(i).status) === "error")
                                                count++
                                        }
                                        return String(count)
                                    }
                                    color: "#E63B3B"
                                    font.pixelSize: 28
                                    font.bold: true
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
