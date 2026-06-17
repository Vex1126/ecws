import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.RealtimeMonitor 1.0

Item {
    id: root

    property var step: null

    readonly property color fgColor: RmDialogTheme.fgColor
    readonly property color mutedColor: RmDialogTheme.mutedColor
    readonly property color borderColor: RmDialogTheme.borderColor
    readonly property bool hasStep: root.step && Object.keys(root.step).length > 0
    readonly property real listInnerWidth: Math.max(80, root.width - 32)

    function badgeInfo(type, methodId) {
        return RmStepTypeHelper.badgeInfo(type, methodId)
    }

    function paramLabel(key) {
        var labels = {
            stabilityThreshold: qsTr("稳定阈值 (mV)"),
            stabilityDuration: qsTr("观测时长 (s)"),
            maxDuration: qsTr("最长静置 (s)"),
            filterPotential: qsTr("电位滤波"),
            filterCurrent: qsTr("电流转换滤波"),
            filterSignal: qsTr("信号滤波"),
            testEAuto: qsTr("测试电位自动"),
            testE: qsTr("测试电位 (V)"),
            stepAmp: qsTr("阶跃振幅 (V)"),
            compensationPct: qsTr("补偿比例 (%)"),
            overshoot: qsTr("过冲 (%)"),
            scope: qsTr("生效范围"),
            calcMode: qsTr("运算模式"),
            manualRs: qsTr("手动 Rs (Ω)"),
            rsMin: qsTr("Rs 下限 (Ω)"),
            rsMax: qsTr("Rs 上限 (Ω)"),
            oscillationCheck: qsTr("振荡判定"),
            failAction: qsTr("失败动作"),
            step1V: qsTr("第1步电压 (V)"),
            step1T: qsTr("第1步时长 (s)"),
            step2V: qsTr("第2步电压 (V)"),
            step2T: qsTr("第2步时长 (s)"),
            step3V: qsTr("第3步电压 (V)"),
            step3T: qsTr("第3步时长 (s)"),
            stirring: qsTr("搅拌开启"),
            rpm: qsTr("转速 (rpm)"),
            rotDeposition: qsTr("沉积时旋转"),
            rotRest: qsTr("静置时旋转"),
            rotRun: qsTr("运行时旋转"),
            rotInterval: qsTr("间隔时旋转"),
            galvanoMode: qsTr("恒电流模式"),
            initE: qsTr("起始电位 (V)"),
            initT: qsTr("持续时间 (s)"),
            step1Val: qsTr("阶跃值1"),
            step1T2: qsTr("阶跃时间1 (s)"),
            step2Val: qsTr("阶跃值2"),
            step2T2: qsTr("阶跃时间2 (s)"),
            stepCount: qsTr("阶跃段数"),
            waitTime: qsTr("等待时间 (s)"),
            waitCondition: qsTr("等待条件"),
            loopTo: qsTr("跳转目标 Ns"),
            nc: qsTr("额外重复次数"),
            loopPrompt: qsTr("运行前提示"),
            loopInterval: qsTr("运行间隔 (s)"),
            triggerType: qsTr("触发类型"),
            ttlLevel: qsTr("TTL 电平")
        }
        return labels[key] || key
    }

    function formatValue(key, value) {
        if (typeof value === "boolean")
            return value ? qsTr("是") : qsTr("否")
        if (key === "scope") {
            if (value === "once") return qsTr("单次")
            if (value === "always") return qsTr("始终")
            if (value === "measure_only") return qsTr("仅测量")
        }
        if (key === "calcMode")
            return value === "auto" ? qsTr("自动") : qsTr("手动")
        if (key === "failAction") {
            if (value === "abort") return qsTr("终止序列")
            if (value === "skip") return qsTr("关闭补偿")
            if (value === "retry") return qsTr("重试")
        }
        if (key === "waitCondition")
            return value === "stable" ? qsTr("等待稳定") : qsTr("定时等待")
        if (key === "loopPrompt")
            return value === "manual" ? qsTr("手动模式") : qsTr("无提示")
        return String(value)
    }

    function configRows() {
        if (!root.step || !root.step.config)
            return []
        var cfg = root.step.config
        var keys = Object.keys(cfg)
        var rows = []
        for (var i = 0; i < keys.length; ++i)
            rows.push({ key: keys[i], value: cfg[keys[i]] })
        return rows
    }

    StackLayout {
        anchors.fill: parent
        currentIndex: root.hasStep ? 1 : 0

        Item {
            ColumnLayout {
                anchors.centerIn: parent
                width: Math.min(parent.width - 24, 180)
                spacing: 12

                SVG {
                    Layout.alignment: Qt.AlignHCenter
                    width: 40
                    height: 40
                    iconName: "info"
                    iconColor: "#86909C"
                    opacity: 0.3
                }

                Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: qsTr("点击左侧步骤查看参数")
                    font.pixelSize: 13
                    color: "#86909C"
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: stepHeaderCol.height + 32

                Column {
                    id: stepHeaderCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 16
                    spacing: 8

                    RowLayout {
                        width: parent.width
                        spacing: 8

                        SVG {
                            Layout.preferredWidth: 16
                            Layout.preferredHeight: 16
                            iconName: root.badgeInfo(root.step ? root.step.type : "", root.step ? root.step.methodId : "").icon
                            iconColor: root.badgeInfo(root.step ? root.step.type : "", root.step ? root.step.methodId : "").color
                        }

                        Label {
                            Layout.fillWidth: true
                            text: String(root.step ? root.step.name || "" : "")
                            font.pixelSize: 14
                            font.weight: Font.Medium
                            color: root.fgColor
                            wrapMode: Text.WordWrap
                            maximumLineCount: 3
                        }
                    }

                    RowLayout {
                        width: parent.width
                        spacing: 8

                        Label {
                            text: "Ns" + String(root.step ? root.step.ns : 0)
                            font.pixelSize: 11
                            font.family: "Consolas, monospace"
                            color: root.mutedColor
                        }

                        Rectangle {
                            radius: 4
                            color: root.badgeInfo(root.step ? root.step.type : "", root.step ? root.step.methodId : "").color + "26"
                            border.width: 1
                            border.color: root.badgeInfo(root.step ? root.step.type : "", root.step ? root.step.methodId : "").color + "80"
                            implicitHeight: 18
                            implicitWidth: badgeLabel.implicitWidth + 12

                            Label {
                                id: badgeLabel
                                anchors.centerIn: parent
                                text: root.badgeInfo(root.step ? root.step.type : "", root.step ? root.step.methodId : "").label
                                font.pixelSize: 10
                                color: root.badgeInfo(root.step ? root.step.type : "", root.step ? root.step.methodId : "").color
                            }
                        }
                    }
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 1
                    color: root.borderColor
                }
            }

            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 0
                clip: true
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                Column {
                    id: paramListCol
                    width: root.listInnerWidth
                    x: 16
                    topPadding: 8
                    bottomPadding: 16
                    spacing: 0

                    Label {
                        visible: root.configRows().length === 0
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        topPadding: 16
                        text: qsTr("暂无已配置参数")
                        font.pixelSize: 13
                        color: root.mutedColor
                        wrapMode: Text.WordWrap
                    }

                    Repeater {
                        model: root.configRows()

                        delegate: Item {
                            required property var modelData

                            width: paramListCol.width
                            implicitHeight: paramRow.implicitHeight + 20

                            RowLayout {
                                id: paramRow
                                width: parent.width
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 0

                                Label {
                                    Layout.maximumWidth: Math.max(64, paramRow.width * 0.56 - 8)
                                    Layout.fillWidth: false
                                    Layout.alignment: Qt.AlignTop
                                    text: root.paramLabel(modelData.key)
                                    font.pixelSize: 12
                                    color: root.mutedColor
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 3
                                }

                                Item {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 8
                                    Layout.preferredHeight: 1
                                }

                                Label {
                                    Layout.fillWidth: false
                                    Layout.maximumWidth: Math.max(48, paramRow.width * 0.44 - 8)
                                    Layout.alignment: Qt.AlignTop | Qt.AlignRight
                                    horizontalAlignment: Text.AlignRight
                                    text: root.formatValue(modelData.key, modelData.value)
                                    font.pixelSize: 12
                                    color: root.fgColor
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 3
                                }
                            }

                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: 1
                                color: root.borderColor
                            }
                        }
                    }
                }
            }
        }
    }
}
