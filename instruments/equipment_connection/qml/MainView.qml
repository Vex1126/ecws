import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.EquipmentConnection 1.0
import qtbase

/**
 * 设备联通 - 设备模块列表，点击查看详情
 *
 * 界面由 device 子进程加载（见 ChildWindow）；调试 TCP/遥测请看该进程日志。
 *
 * showPage：是否显示界面，默认 true。主程序可设置 MainView.showPage = false，仅后台加载插件。
 * 也可在 init 时传入：equipmentConn.init("", false)
 */
Item {
    id: root
    anchors.fill: parent

    /// 是否显示列表与详情相关 UI，默认 true（与 EquipmentConnection.showPage 同步）
    property alias showPage: equipmentConn.showPage

    /// 每秒递增一次，刷新连接状态与各插件遥测显示（与 deviceTelemetryChanged 解耦，避免过高频率）
    property int telemetryGen: 0

    /// Workstation 联调日志（下行显示最新在上）
    property string wsLogText: ""
    /// 心跳统计：从 workstationTrace 日志行里自动识别
    property int heartbeatCount: 0
    /// 「接收诊断」计数：按 Status 异步推送条数统计（如 Status: state=0 mode=0）
    property int wsRxDiagCount: 0
    /// 心跳窗口：Status / 心跳解析 / 接收诊断 统一滚动列表（最新在上）
    property string heartbeatPanelText: ""
    property var heartbeatPanelLines: []
    /// 心跳窗口日志最多显示行数（可配置）
    property int heartbeatLogMaxLines: 100

    function appendLimitedLine(lines, lineText, maxLines) {
        lines.unshift(lineText)
        if (lines.length > maxLines)
            lines.splice(maxLines, lines.length - maxLines)
        return lines
    }

    function appendHeartbeatPanelLine(prefixedLine) {
        heartbeatPanelLines = appendLimitedLine(heartbeatPanelLines, prefixedLine, heartbeatLogMaxLines)
        heartbeatPanelText = heartbeatPanelLines.join("\n")
    }

    function appendWsLine(line) {
        var t = Qt.formatTime(new Date(), "hh:mm:ss.zzz")
        var s = (line || "").toString()
        var lower = s.toLowerCase()
        var prefixed = "[" + t + "] " + s

        // [WS RX…] 接收字节诊断（不进上方联调区；不计入「接收诊断」次数）
        var isRxDiag = s.indexOf("[WS RX bytes]") >= 0 || s.indexOf("[WS RX]") >= 0
        if (isRxDiag) {
            // 解码统计行不在「心跳信息」区展示
            if (s.indexOf("[WS RX] decoded") >= 0)
                return
            appendHeartbeatPanelLine(prefixed)
            return
        }

        // Status 异步推送：只显示在下方心跳区；「接收诊断」按 Status 条数累计
        var isStatus = s.indexOf("Status:") >= 0
        if (isStatus) {
            wsRxDiagCount++
            appendHeartbeatPanelLine(prefixed)
            return
        }

        // 心跳相关解析日志：只显示在下方心跳区
        var isHb = s.indexOf("心跳") >= 0 || lower.indexOf("heartbeat") >= 0 || lower.indexOf("linkheartbeat") >= 0
        if (isHb) {
            heartbeatCount++
            appendHeartbeatPanelLine(prefixed)
            return
        }

        // 其余进入联调日志区
        wsLogText = prefixed + "\n" + wsLogText
        if (wsLogText.length > 20000)
            wsLogText = wsLogText.slice(0, 20000)
    }

    /** 详情表格行（质谱 / 液相全参数清单 + 当前值）。不展示「质谱文件与配置」分组。 */
    function detailTelemetryRows() {
        root.telemetryGen
        if (!detailDialog.pluginId.length)
            return []
        var rows = []
        if (detailDialog.pluginId === "mass_spectrometer")
            rows = equipmentConn.msTelemetryRows()
        else if (detailDialog.pluginId === "liquid_chromatograph")
            rows = equipmentConn.lcTelemetryRows()
        else
            return []
        if (detailDialog.pluginId !== "mass_spectrometer")
            return rows
        var filtered = []
        for (var i = 0; i < rows.length; i++) {
            var row = rows[i]
            var g = row.group !== undefined ? row.group : ""
            if (g.indexOf("质谱文件与配置") < 0)
                filtered.push(row)
        }
        return filtered
    }

    EquipmentConnection {
        id: equipmentConn
        objectName: "globalEquipmentConn"
        Component.onCompleted: equipmentConn.init("")
    }

    Connections {
        target: equipmentConn
        enabled: equipmentConn.workstationSupported
        function onWorkstationTrace(line) {
            appendWsLine(line)
        }
    }

    Timer {
        id: refreshTimer
        interval: 1000
        repeat: true
        running: equipmentConn.showPage && root.visible
        onRunningChanged: {
            if (running)
                root.telemetryGen++
        }
        onTriggered: root.telemetryGen++
    }

    Connections {
        target: equipmentConn
        function onTelemetryTableChanged() {
            root.telemetryGen++
        }
        function onShowPageChanged() {
            if (!equipmentConn.showPage)
                detailDialog.close()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.spacingM
        spacing: Theme.spacingM
        visible: equipmentConn.showPage

        RowLayout {
            Layout.fillWidth: true
            Label {
                text: qsTr("设备模块")
                font.pixelSize: Theme.fontSizeSmall
                font.bold: true
                color: Theme.textPrimary
            }
            Item { Layout.fillWidth: true }
            Rectangle {
                width: 10
                height: 10
                radius: 5
                color: {
                    root.telemetryGen
                    return equipmentConn.canConnected ? Theme.successColor : Theme.textDisabled
                }
            }
            Label {
                text: {
                    root.telemetryGen
                    return equipmentConn.canConnected ? qsTr("已连接") : qsTr("未连接")
                }
                font.pixelSize: Theme.fontSizeCaption
                color: Theme.textSecondary
            }
        }

        Label {
            text: equipmentConn.lastError
            visible: equipmentConn.lastError.length > 0
            font.pixelSize: Theme.fontSizeCaption
            color: Theme.errorColor
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingM
            Label {
                text: qsTr("开机自检")
                font.pixelSize: Theme.fontSizeCaption
                font.bold: true
                color: Theme.textPrimary
            }
            Item { Layout.fillWidth: true }
            Label {
                text: equipmentConn.postState === "idle" ? qsTr("未执行")
                    : equipmentConn.postState === "running" ? qsTr("进行中…")
                    : equipmentConn.postState === "passed" ? qsTr("通过")
                    : equipmentConn.postState === "failed" ? qsTr("未通过")
                    : equipmentConn.postState
                font.pixelSize: Theme.fontSizeCaption
                color: equipmentConn.postState === "passed" ? Theme.successColor
                    : equipmentConn.postState === "failed" ? Theme.errorColor
                    : Theme.textSecondary
            }
            Button {
                text: qsTr("运行自检")
                enabled: !equipmentConn.postRunning
                onClicked: equipmentConn.runPowerOnSelfTest()
            }
        }

        Label {
            visible: equipmentConn.postReport.length > 0
            text: equipmentConn.postReport
            font.pixelSize: Theme.fontSizeCaption
            font.family: "Consolas, monospace"
            color: Theme.textPrimary
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        // 下位机 Workstation 联调（protobuf+加密）：断线重连、D1–D6、长时间压测
        Frame {
            visible: equipmentConn.workstationSupported
            Layout.fillWidth: true
            padding: Theme.spacingM
            background: Rectangle {
                color: Theme.surfaceColor
                border.color: Theme.borderColor
                radius: Theme.radiusSmall
            }

            ColumnLayout {
                width: parent.width
                spacing: Theme.spacingS

                Label {
                    text: qsTr("Workstation 联调（TCP/CAN + 协议）")
                    font.pixelSize: Theme.fontSizeCaption
                    font.bold: true
                    color: Theme.textPrimary
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingS
                    Button {
                        text: qsTr("断开传输")
                        onClicked: equipmentConn.workstationDisconnectTransport()
                    }
                    Button {
                        text: qsTr("重连传输")
                        onClicked: equipmentConn.workstationReconnectTransport()
                    }
                    Button {
                        text: qsTr("附着会话")
                        onClicked: equipmentConn.workstationAttachSession()
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingS
                    Button {
                        text: qsTr("读版本 (D1)")
                        onClicked: equipmentConn.workstationRequestVersion(5000)
                    }
                    Button {
                        text: qsTr("启动 (D2)")
                        onClicked: equipmentConn.workstationStart(8000)
                    }
                    Button {
                        text: qsTr("暂停")
                        onClicked: equipmentConn.workstationPause(8000)
                    }
                    Button {
                        text: qsTr("停止")
                        onClicked: equipmentConn.workstationStop(8000)
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingS
                    SpinBox {
                        id: dataLenSpin
                        from: 1
                        to: 100000
                        value: 100
                        editable: true
                    }
                    Button {
                        text: qsTr("读数")
                        onClicked: equipmentConn.workstationReadData(0, dataLenSpin.value, 5000)
                    }
                    Button {
                        text: qsTr("读配置")
                        onClicked: equipmentConn.workstationGetConfigure(5000)
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingS
                    TextField {
                        id: cmdField
                        Layout.fillWidth: true
                        placeholderText: qsTr("自定义命令 (D3)")
                        selectByMouse: true
                    }
                    Button {
                        text: qsTr("发送命令")
                        onClicked: equipmentConn.workstationRunCommand(cmdField.text, 8000)
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingS
                    Label {
                        text: qsTr("稳定性：间隔 ms")
                        font.pixelSize: Theme.fontSizeCaption
                        color: Theme.textSecondary
                    }
                    SpinBox {
                        id: stressIntervalSpin
                        from: 200
                        to: 600000
                        stepSize: 100
                        value: 2000
                        editable: true
                    }
                    Label {
                        text: qsTr("次数(0=无限)")
                        font.pixelSize: Theme.fontSizeCaption
                        color: Theme.textSecondary
                    }
                    SpinBox {
                        id: stressCountSpin
                        from: 0
                        to: 1000000
                        value: 0
                        editable: true
                    }
                    Button {
                        text: qsTr("开始压测")
                        onClicked: equipmentConn.workstationStressStart(stressIntervalSpin.value, stressCountSpin.value)
                    }
                    Button {
                        text: qsTr("停止压测")
                        onClicked: equipmentConn.workstationStressStop()
                    }
                }

                ScrollView {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 160
                    clip: true
                    TextArea {
                        width: parent.width
                        readOnly: true
                        wrapMode: Text.Wrap
                        text: root.wsLogText
                        font.family: "Consolas, monospace"
                        font.pixelSize: Theme.fontSizeCaption
                        color: Theme.textPrimary
                        background: Rectangle {
                            color: Theme.backgroundColor
                            border.color: Theme.borderColor
                            radius: Theme.radiusSmall
                        }
                    }
                }

                // 心跳窗口：展示最近识别到的心跳日志信息
                Frame {
                    Layout.fillWidth: true
                    padding: Theme.spacingM
                    background: Rectangle {
                        color: Theme.surfaceColor
                        border.color: Theme.borderColor
                        radius: Theme.radiusSmall
                    }

                    ColumnLayout {
                        width: parent.width
                        spacing: Theme.spacingS

                        Label {
                            text: qsTr("心跳信息")
                            font.pixelSize: Theme.fontSizeCaption
                            font.bold: true
                            color: Theme.textSecondary
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.spacingS

                            Label {
                                text: qsTr("已识别")
                                font.pixelSize: Theme.fontSizeCaption
                                color: Theme.textSecondary
                            }
                            Label {
                                text: heartbeatCount.toString()
                                font.pixelSize: Theme.fontSizeCaption
                                color: Theme.textPrimary
                                font.family: "Consolas, monospace"
                            }

                            Item { Layout.fillWidth: true }

                            Label {
                                text: qsTr("接收诊断")
                                font.pixelSize: Theme.fontSizeCaption
                                color: Theme.textSecondary
                            }
                            Label {
                                text: wsRxDiagCount.toString()
                                font.pixelSize: Theme.fontSizeCaption
                                color: Theme.textPrimary
                                font.family: "Consolas, monospace"
                            }
                        }

                        ScrollView {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 96
                            clip: true
                            TextArea {
                                width: parent.width
                                readOnly: true
                                wrapMode: Text.Wrap
                                text: heartbeatPanelText.length ? heartbeatPanelText : qsTr("等待心跳日志…")
                                font.family: "Consolas, monospace"
                                font.pixelSize: Theme.fontSizeCaption
                                color: Theme.textPrimary
                                background: Rectangle {
                                    color: Theme.backgroundColor
                                    border.color: Theme.borderColor
                                    radius: Theme.radiusSmall
                                }
                            }
                        }
                    }
                }
            }
        }

        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            ListView {
                id: listView
                width: parent.width
                model: equipmentConn.deviceModel
                spacing: Theme.spacingS

                delegate: Rectangle {
                    required property int index
                    required property string displayName
                    required property string liveStatus
                    required property string pluginId
                    required property string qmlModuleUri
                    required property string qmlMainComponent

                    width: ListView.view.width
                    height: 56
                    radius: Theme.radiusSmall
                    color: mouseArea.containsMouse ? Theme.backgroundColor : Theme.surfaceColor
                    border.color: Theme.borderColor
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Theme.spacingM
                        spacing: Theme.spacingM

                        Rectangle {
                            width: 8
                            height: 8
                            radius: 4
                            color: Theme.primaryColor
                            Layout.alignment: Qt.AlignVCenter
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Label {
                                text: displayName
                                font.pixelSize: Theme.fontSizeCaption
                                font.bold: true
                                color: Theme.textPrimary
                            }
                            Label {
                                text: {
                                    root.telemetryGen
                                    var line = equipmentConn.pluginLiveStatus(pluginId)
                                    return line.length ? line.split("\n")[0] : liveStatus.split("\n")[0]
                                }
                                font.pixelSize: Theme.fontSizeCaption
                                color: Theme.textSecondary
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                Layout.fillWidth: true
                            }
                        }

                        Button {
                            text: qsTr("详情")
                            flat: true
                            onClicked: {
                                detailDialog.displayName = displayName
                                detailDialog.pluginId = pluginId
                                root.telemetryGen++
                                detailDialog.open()
                            }
                        }
                    }

                    MouseArea {
                        id: mouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.NoButton
                    }
                }
            }
        }
    }

    Dialog {
        id: detailDialog
        title: qsTr("设备详情")
        modal: true
        standardButtons: Dialog.Ok
        width: Math.min(900, root.width > 0 ? root.width - 24 : 900)

        property string displayName: ""
        property string pluginId: ""

        parent: root.Window.window !== null ? root.Window.window : root
        anchors.centerIn: parent

        background: Rectangle {
            color: Theme.surfaceColor
            border.color: Theme.borderColor
            radius: Theme.radiusMedium
        }

        header: Label {
            text: detailDialog.displayName.length
                ? qsTr("详情 — %1").arg(detailDialog.displayName)
                : detailDialog.title
            font.pixelSize: Theme.fontSizeBody
            font.bold: true
            color: Theme.textPrimary
            leftPadding: Theme.spacingL
            topPadding: Theme.spacingM
        }

        contentItem: ScrollView {
            id: detailScroll
            clip: true
            implicitHeight: Math.min(520, detailColumn.implicitHeight)
            ColumnLayout {
                id: detailColumn
                width: detailScroll.availableWidth
                spacing: Theme.spacingM

                Label {
                    text: qsTr("下位机上报数据（参数清单）")
                    font.pixelSize: Theme.fontSizeCaption
                    font.bold: true
                    color: Theme.textSecondary
                    Layout.fillWidth: true
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingS
                    Label {
                        text: qsTr("分组")
                        font.bold: true
                        font.pixelSize: Theme.fontSizeCaption
                        color: Theme.textSecondary
                        Layout.preferredWidth: 120
                    }
                    Label {
                        text: qsTr("参数")
                        font.bold: true
                        font.pixelSize: Theme.fontSizeCaption
                        color: Theme.textSecondary
                        Layout.preferredWidth: 220
                    }
                    Label {
                        text: qsTr("单位")
                        font.bold: true
                        font.pixelSize: Theme.fontSizeCaption
                        color: Theme.textSecondary
                        Layout.preferredWidth: 56
                    }
                    Label {
                        text: qsTr("数值")
                        font.bold: true
                        font.pixelSize: Theme.fontSizeCaption
                        color: Theme.textSecondary
                        Layout.fillWidth: true
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.dividerColor
                }

                Repeater {
                    model: detailTelemetryRows()
                    delegate: RowLayout {
                        spacing: Theme.spacingS
                        Layout.fillWidth: true
                        property var row: (typeof modelData !== "undefined") ? modelData : ({})
                        Label {
                            text: row.group !== undefined ? row.group : ""
                            font.pixelSize: Theme.fontSizeCaption
                            color: Theme.textSecondary
                            wrapMode: Text.WordWrap
                            Layout.preferredWidth: 120
                        }
                        Label {
                            text: row.name !== undefined ? row.name : ""
                            font.pixelSize: Theme.fontSizeCaption
                            color: Theme.textPrimary
                            wrapMode: Text.WordWrap
                            Layout.preferredWidth: 220
                        }
                        Label {
                            text: row.unit !== undefined ? row.unit : ""
                            font.pixelSize: Theme.fontSizeCaption
                            color: Theme.textSecondary
                            Layout.preferredWidth: 56
                        }
                        Label {
                            text: row.value !== undefined ? row.value : "—"
                            font.pixelSize: Theme.fontSizeCaption
                            font.family: "Consolas, monospace"
                            color: Theme.textPrimary
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.dividerColor
                }

                Label {
                    text: qsTr("通信链路（实时）")
                    font.pixelSize: Theme.fontSizeCaption
                    font.bold: true
                    color: Theme.textSecondary
                    Layout.fillWidth: true
                }
                Label {
                    text: {
                        root.telemetryGen
                        return equipmentConn.canLiveStatusLine
                    }
                    font.pixelSize: Theme.fontSizeCaption
                    color: Theme.textPrimary
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }
        }
    }
}
