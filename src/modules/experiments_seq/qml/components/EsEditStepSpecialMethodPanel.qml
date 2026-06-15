import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

ColumnLayout {
    id: panelRoot

    property var editConfig: ({})
    property string methodId: ""
    signal patchConfig(var patch)

    readonly property color fgColor: "#1D2129"
    readonly property color mutedColor: "#86909C"
    readonly property color borderColor: "#E8E8E8"
    readonly property color sectionBg: "#33F5F5F5"
    readonly property color primaryColor: Theme.inesaPrimaryBlue

    readonly property var filtersPe: ["自动", "无", "150 kHz", "15 kHz", "1500 Hz", "150 Hz", "15 Hz", "1.5 Hz"]
    readonly property var filtersI: ["自动", "无", "32 kHz", "3200 Hz", "320 Hz", "32 Hz", "3.2 Hz", "0.32 Hz", "0.032 Hz"]

    Layout.fillWidth: true
    spacing: 16

    function num(key, def) {
        var v = editConfig[key]
        return v !== undefined ? v : def
    }

    function patch(patch) {
        panelRoot.patchConfig(Object.assign({}, editConfig, patch))
    }

    component HintLabel: Label {
        Layout.fillWidth: true
        font.pixelSize: 11
        color: panelRoot.mutedColor
        wrapMode: Text.WordWrap
    }

    component SectionCard: Rectangle {
        property string title: ""
        default property alias content: cardCol.data
        Layout.fillWidth: true
        implicitHeight: cardCol.implicitHeight + 32
        radius: 8
        color: panelRoot.sectionBg
        border.width: 1
        border.color: panelRoot.borderColor
        ColumnLayout {
            id: cardCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 16
            spacing: 16
            Label {
                visible: title.length > 0
                text: title
                font.pixelSize: 12
                font.weight: Font.Medium
                color: "#991D2129"
            }
        }
    }

    component NumField: ColumnLayout {
        property string label: ""
        property string hint: ""
        property string unit: ""
        property string configKey: ""
        property real defaultValue: 0
        property real minimumValue: 0
        property real maximumValue: 9999
        property bool isFloat: false
        property bool fieldEnabled: true

        Layout.fillWidth: true
        spacing: 8
        Label { Layout.fillWidth: true; text: label; font.pixelSize: 13; color: panelRoot.fgColor; wrapMode: Text.WordWrap }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            TextField {
                id: field
                Layout.fillWidth: true
                enabled: fieldEnabled
                opacity: fieldEnabled ? 1.0 : 0.4
                font.pixelSize: 14
                color: panelRoot.fgColor
                padding: 8; leftPadding: 16; rightPadding: 16
                selectByMouse: true
                text: {
                    var v = panelRoot.num(configKey, defaultValue)
                    return isFloat ? String(v) : String(Math.round(v))
                }
                background: Rectangle {
                    radius: 8
                    border.width: 1
                    border.color: field.activeFocus ? panelRoot.primaryColor : panelRoot.borderColor
                    color: "#FFFFFF"
                }
                onEditingFinished: commit()
                onAccepted: commit()
                function commit() {
                    var n = isFloat ? parseFloat(text) : parseInt(text, 10)
                    if (isNaN(n)) n = defaultValue
                    n = Math.max(minimumValue, Math.min(maximumValue, n))
                    var p = {}; p[configKey] = n; panelRoot.patch(p)
                    text = isFloat ? String(n) : String(Math.round(n))
                }
            }
            Label {
                visible: unit.length > 0
                text: unit
                font.pixelSize: 13
                color: panelRoot.mutedColor
                Layout.preferredWidth: unit.length > 2 ? 40 : 32
            }
        }
        HintLabel { visible: hint.length > 0; text: hint }
    }

    component SelectField: ColumnLayout {
        property string label: ""
        property string subLabel: ""
        property string configKey: ""
        property var options: []
        property string defaultValue: "自动"
        Layout.fillWidth: true
        spacing: 8
        Label {
            Layout.fillWidth: true
            text: subLabel.length > 0 ? (label + " " + subLabel) : label
            font.pixelSize: 13
            color: panelRoot.fgColor
            wrapMode: Text.WordWrap
        }
        ComboBox {
            Layout.fillWidth: true
            model: options
            currentIndex: Math.max(0, options.indexOf(panelRoot.num(configKey, defaultValue)))
            onActivated: { var p = {}; p[configKey] = currentText; panelRoot.patch(p) }
        }
    }

    component CompactRadio: RadioButton {
        id: control
        readonly property real outerSize: 14
        readonly property real innerSize: 8
        Layout.preferredWidth: outerSize
        Layout.preferredHeight: outerSize
        Layout.alignment: Qt.AlignTop
        Layout.topMargin: 2
        spacing: 0; padding: 0
        indicator: Item {
            implicitWidth: control.outerSize
            implicitHeight: control.outerSize
            x: control.leftPadding + (control.availableWidth - width) / 2
            y: control.topPadding + (control.availableHeight - height) / 2
            Rectangle {
                anchors.fill: parent; radius: width / 2; color: "transparent"
                border.width: 1.5
                border.color: control.checked ? panelRoot.primaryColor : panelRoot.borderColor
            }
            Rectangle {
                anchors.centerIn: parent
                width: control.innerSize; height: control.innerSize; radius: width / 2
                color: panelRoot.primaryColor
                visible: control.checked
            }
        }
        contentItem: Item { implicitWidth: 0; implicitHeight: 0 }
    }

    component CompactCheckBox: CheckBox {
        id: control
        readonly property real boxSize: 14
        Layout.preferredWidth: boxSize
        Layout.preferredHeight: boxSize
        Layout.alignment: Qt.AlignTop
        Layout.topMargin: 2
        spacing: 0; padding: 0
        indicator: Item {
            implicitWidth: control.boxSize
            implicitHeight: control.boxSize
            x: control.leftPadding + (control.availableWidth - width) / 2
            y: control.topPadding + (control.availableHeight - height) / 2
            Rectangle {
                anchors.fill: parent; radius: 3
                color: control.checked ? panelRoot.primaryColor : "#FFFFFF"
                border.width: 1.5
                border.color: control.checked ? panelRoot.primaryColor : panelRoot.borderColor
            }
            Label {
                anchors.centerIn: parent
                text: "\u2713"
                font.pixelSize: 10
                font.weight: Font.Bold
                color: "#FFFFFF"
                visible: control.checked
            }
        }
        contentItem: Item { implicitWidth: 0; implicitHeight: 0 }
    }

    // ── PRE-001 OCP ──
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 16
        visible: panelRoot.methodId === "PRE-001"

        HintLabel { text: qsTr("在开路条件下监测电极电位，待电位稳定后进入下一步骤。"); font.pixelSize: 13 }

        SectionCard {
            title: qsTr("稳定判定")
            RowLayout {
                Layout.fillWidth: true
                spacing: 16
                NumField {
                    Layout.fillWidth: true; Layout.preferredWidth: 0
                    label: qsTr("电位稳定阈值"); hint: qsTr("判稳窗口内波动小于该值即视为平衡")
                    unit: "mV"; configKey: "stabilityThreshold"; defaultValue: 1
                    minimumValue: 0.001; maximumValue: 100; isFloat: true
                }
                NumField {
                    Layout.fillWidth: true; Layout.preferredWidth: 0
                    label: qsTr("稳定观测时长"); hint: qsTr("电位持续稳定的连续时长才算平衡")
                    unit: "s"; configKey: "stabilityDuration"; defaultValue: 30
                    minimumValue: 1; maximumValue: 86400
                }
            }
            NumField {
                label: qsTr("最长静置时间"); hint: qsTr("兜底保护：到达该时间强制终止，防止无限待机")
                unit: "s"; configKey: "maxDuration"; defaultValue: 1800
                minimumValue: 1; maximumValue: 100000
            }
        }

        SectionCard {
            title: qsTr("硬件模拟滤波")
            SelectField { label: qsTr("电位滤波"); subLabel: qsTr("(Potential Filter)"); configKey: "filterPotential"; options: panelRoot.filtersPe }
            SelectField { label: qsTr("电流转换滤波"); subLabel: qsTr("(i/E Conv Filter)"); configKey: "filterCurrent"; options: panelRoot.filtersI }
            SelectField { label: qsTr("信号滤波"); subLabel: qsTr("(Signal Filter)"); configKey: "filterSignal"; options: panelRoot.filtersPe }
            HintLabel { text: qsTr("长时 OCP 建议手动切低频（0.15 Hz / 1.5 Hz）以压制基线漂移噪声") }
        }
    }

    // ── PRE-002 iR ──
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 16
        visible: panelRoot.methodId === "PRE-002"

        HintLabel { text: qsTr("执行阶跃脉冲扫描，自动测定溶液电阻 Rs、RC 常数，并按设定比例施加欧姆补偿。"); font.pixelSize: 13 }

        SectionCard {
            title: qsTr("测试参数")
            NumField {
                label: qsTr("测试电位 (V)"); hint: qsTr("无电化学反应的平衡电位，范围 -10 ~ +10 V")
                unit: "V"; configKey: "testE"; defaultValue: 0; minimumValue: -10; maximumValue: 10; isFloat: true
                fieldEnabled: !panelRoot.num("testEAuto", false)
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                CompactCheckBox {
                    checked: panelRoot.num("testEAuto", false) === true
                    onToggled: panelRoot.patch({ testEAuto: checked })
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Label { text: qsTr("自动获取上一步骤 OCP 值"); font.pixelSize: 14; color: panelRoot.fgColor }
                    HintLabel { text: qsTr("当上一步骤开启了 OCP 测量，测量结果将自动作为本步骤的测试电位（输入框置灰）") }
                }
            }
            NumField {
                label: qsTr("阶跃振幅 (V)"); hint: qsTr("施加微小电位扰动脉冲，用来采集电流响应计算溶液电阻。数值范围：0.01 V ~ 0.25 V")
                unit: "V"; configKey: "stepAmp"; defaultValue: 0.05; minimumValue: 0.01; maximumValue: 0.25; isFloat: true
            }
            NumField {
                label: qsTr("补偿比例 (%)"); hint: qsTr("实际投入补偿的溶液电阻占测得总阻值的百分比。数值范围：0% ~ 200%")
                unit: "%"; configKey: "compensationPct"; defaultValue: 85; minimumValue: 0; maximumValue: 200
            }
            NumField {
                label: qsTr("过冲 (%)"); hint: qsTr("系统稳定判定阈值，限制正反馈强度，防止恒电位仪自激振荡。数值范围：0% ~ 100%")
                unit: "%"; configKey: "overshoot"; defaultValue: 2; minimumValue: 0; maximumValue: 100; isFloat: true
            }
        }

        SectionCard {
            title: qsTr("启动控制")
            Label { text: qsTr("iR 降补偿生效范围"); font.pixelSize: 14; color: panelRoot.fgColor }
            RowLayout {
                spacing: 10
                CompactRadio { checked: panelRoot.num("scope", "once") === "once"; onClicked: panelRoot.patch({ scope: "once" }) }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 2
                    Label { text: qsTr("单次"); font.pixelSize: 14; color: panelRoot.fgColor }
                    HintLabel { text: qsTr("仅下一段步骤启用，步骤结束自动关闭") }
                }
            }
            RowLayout {
                spacing: 10
                CompactRadio { checked: panelRoot.num("scope", "once") === "always"; onClicked: panelRoot.patch({ scope: "always" }) }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 2
                    Label { text: qsTr("始终"); font.pixelSize: 14; color: panelRoot.fgColor }
                    HintLabel { text: qsTr("整条实验序列全程持续开启") }
                }
            }
            RowLayout {
                spacing: 10
                CompactRadio { checked: panelRoot.num("scope", "once") === "measure_only"; onClicked: panelRoot.patch({ scope: "measure_only" }) }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 2
                    Label { text: qsTr("仅测量不补偿"); font.pixelSize: 14; color: panelRoot.fgColor }
                    HintLabel { text: qsTr("只记录 Rs 数据，不应用补偿") }
                }
            }
            Label { text: qsTr("iR 降补偿运算模式"); font.pixelSize: 14; color: panelRoot.fgColor; Layout.topMargin: 8 }
            RowLayout {
                spacing: 10
                CompactRadio { checked: panelRoot.num("calcMode", "auto") === "auto"; onClicked: panelRoot.patch({ calcMode: "auto" }) }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 2
                    Label { text: qsTr("自动"); font.pixelSize: 14; color: panelRoot.fgColor }
                    HintLabel { text: qsTr("使用实测的溶液电阻 Rs") }
                }
            }
            RowLayout {
                spacing: 10
                CompactRadio { checked: panelRoot.num("calcMode", "auto") === "manual"; onClicked: panelRoot.patch({ calcMode: "manual" }) }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 2
                    Label { text: qsTr("手动"); font.pixelSize: 14; color: panelRoot.fgColor }
                    HintLabel { text: qsTr("使用手动输入的溶液电阻 Rs，适用于已知稳定阻值的体系") }
                }
            }
            NumField {
                visible: panelRoot.num("calcMode", "auto") === "manual"
                label: qsTr("手动 Rs"); unit: "Ω"; configKey: "manualRs"
                defaultValue: 10; minimumValue: 0; maximumValue: 999999; isFloat: true
            }
        }

        SectionCard {
            title: qsTr("判定拦截")
            RowLayout {
                Layout.fillWidth: true
                spacing: 16
                NumField {
                    Layout.fillWidth: true; Layout.preferredWidth: 0
                    label: qsTr("Rs 下限"); unit: "Ω"; configKey: "rsMin"
                    defaultValue: 0.5; minimumValue: 0; maximumValue: 999999; isFloat: true
                }
                NumField {
                    Layout.fillWidth: true; Layout.preferredWidth: 0
                    label: qsTr("Rs 上限"); hint: qsTr("实测 Rs 超过区间时，触发失败保护动作")
                    unit: "Ω"; configKey: "rsMax"; defaultValue: 50; minimumValue: 0; maximumValue: 999999
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                CompactCheckBox {
                    checked: panelRoot.num("oscillationCheck", true) === true
                    onToggled: panelRoot.patch({ oscillationCheck: checked })
                }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 2
                    Label { text: qsTr("启用稳定性振荡判定拦截"); font.pixelSize: 14; color: panelRoot.fgColor }
                    HintLabel { text: qsTr("波形无持续阻尼振荡，过冲峰值不超过设定的过冲阈值。否则，触发失败保护动作") }
                }
            }
            Label { text: qsTr("失败后保护动作"); font.pixelSize: 14; color: panelRoot.fgColor; Layout.topMargin: 8 }
            RowLayout {
                spacing: 10
                CompactRadio { checked: panelRoot.num("failAction", "abort") === "abort"; onClicked: panelRoot.patch({ failAction: "abort" }) }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 2
                    Label { text: qsTr("终止序列"); font.pixelSize: 14; color: panelRoot.fgColor }
                    HintLabel { text: qsTr("弹窗提示补偿不合格，序列终止，等待人工排查") }
                }
            }
            RowLayout {
                spacing: 10
                CompactRadio { checked: panelRoot.num("failAction", "abort") === "skip"; onClicked: panelRoot.patch({ failAction: "skip" }) }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 2
                    Label { text: qsTr("关闭补偿"); font.pixelSize: 14; color: panelRoot.fgColor }
                    HintLabel { text: qsTr("关闭补偿，后续步骤继续执行，日志标注\"补偿失效\"") }
                }
            }
            RowLayout {
                spacing: 10
                CompactRadio { checked: panelRoot.num("failAction", "abort") === "retry"; onClicked: panelRoot.patch({ failAction: "retry" }) }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 2
                    Label { text: qsTr("重试机制"); font.pixelSize: 14; color: panelRoot.fgColor }
                    HintLabel { text: qsTr("自动重复测试 2 次，仍不合格则终止序列") }
                }
            }
        }
    }

    // ── ELE-001 电极预处理 ──
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 16
        visible: panelRoot.methodId === "ELE-001"

        HintLabel { text: qsTr("电化学抛光、氧化还原活化或清洁扫描，提升电极表面响应稳定性。"); font.pixelSize: 13 }

        SectionCard {
            title: qsTr("第 1 步")
            RowLayout {
                Layout.fillWidth: true; spacing: 16
                NumField {
                    Layout.fillWidth: true; Layout.preferredWidth: 0
                    label: qsTr("电压 (V)"); hint: qsTr("正电位阳极清洁氧化，负电位阴极还原活化。数值范围：-10 ~ +10 V")
                    unit: "V"; configKey: "step1V"; defaultValue: 5; minimumValue: -10; maximumValue: 10; isFloat: true
                }
                NumField {
                    Layout.fillWidth: true; Layout.preferredWidth: 0
                    label: qsTr("时间 (s)"); hint: qsTr("维持本段电压的持续时长，到时间自动跳转第二步。数值范围：1 ~ 9999 s")
                    unit: "s"; configKey: "step1T"; defaultValue: 5; minimumValue: 1; maximumValue: 9999
                }
            }
        }
        SectionCard {
            title: qsTr("第 2 步")
            RowLayout {
                Layout.fillWidth: true; spacing: 16
                NumField {
                    Layout.fillWidth: true; Layout.preferredWidth: 0
                    label: qsTr("电压 (V)"); hint: qsTr("第二段极化电位，可切换正负、升降电压梯度清洁。数值范围：-10 ~ +10 V")
                    unit: "V"; configKey: "step2V"; defaultValue: 8; minimumValue: -10; maximumValue: 10; isFloat: true
                }
                NumField {
                    Layout.fillWidth: true; Layout.preferredWidth: 0
                    label: qsTr("时间 (s)"); hint: qsTr("第二段恒压保持时长，结束自动跳转第三步。数值范围：1 ~ 9999 s")
                    unit: "s"; configKey: "step2T"; defaultValue: 8; minimumValue: 1; maximumValue: 9999
                }
            }
        }
        SectionCard {
            title: qsTr("第 3 步")
            RowLayout {
                Layout.fillWidth: true; spacing: 16
                NumField {
                    Layout.fillWidth: true; Layout.preferredWidth: 0
                    label: qsTr("电压 (V)"); hint: qsTr("第三段收尾极化电位，梯度加高 / 反向抛光。数值范围：-10 ~ +10 V")
                    unit: "V"; configKey: "step3V"; defaultValue: 10; minimumValue: -10; maximumValue: 10; isFloat: true
                }
                NumField {
                    Layout.fillWidth: true; Layout.preferredWidth: 0
                    label: qsTr("时间 (s)"); hint: qsTr("第三段恒压保持时长，全部三步跑完即结束预处理工序。数值范围：1 ~ 9999 s")
                    unit: "s"; configKey: "step3T"; defaultValue: 10; minimumValue: 1; maximumValue: 9999
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true; spacing: 10
            CompactCheckBox {
                checked: panelRoot.num("stirring", true) === true
                onToggled: panelRoot.patch({ stirring: checked })
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                Label { text: qsTr("搅拌开启"); font.pixelSize: 14; color: panelRoot.fgColor }
                HintLabel { text: qsTr("仅外接搅拌器硬件时生效；预处理加压全程同步搅拌电解液，冲走电极表面剥离的杂质、气泡，提升清洁效果；无搅拌硬件时勾选无效") }
            }
        }
    }

    // ── PER-001 旋转电极 ──
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 16
        visible: panelRoot.methodId === "PER-001"

        HintLabel { text: qsTr("设定旋转圆盘电极转速，支持启停与分阶段转速控制。"); font.pixelSize: 13 }

        NumField {
            label: qsTr("转速 (rpm)"); hint: qsTr("设定电极旋转速度，范围 0 ~ 10000 rpm；0 为停止旋转")
            unit: "rpm"; configKey: "rpm"; defaultValue: 1000; minimumValue: 0; maximumValue: 10000
        }
        HintLabel { text: qsTr("仪器输出 0–10 V 对应 0–10000 rpm 驱动信号；转速越大电解液对流扩散速度越快") }

        SectionCard {
            title: qsTr("旋转阶段控制")
            RowLayout {
                Layout.fillWidth: true; spacing: 10
                CompactCheckBox { checked: panelRoot.num("rotDeposition", true) === true; onToggled: panelRoot.patch({ rotDeposition: checked }) }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 2
                    Label { text: qsTr("沉积时间旋转"); font.pixelSize: 14; color: panelRoot.fgColor }
                    HintLabel { text: qsTr("仅溶出伏安、金属电沉积类实验生效；在金属富集沉积阶段持续旋转，带动金属离子均匀吸附到电极表面") }
                }
            }
            RowLayout {
                Layout.fillWidth: true; spacing: 10
                CompactCheckBox { checked: panelRoot.num("rotRest", true) === true; onToggled: panelRoot.patch({ rotRest: checked }) }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 2
                    Label { text: qsTr("静置时间旋转"); font.pixelSize: 14; color: panelRoot.fgColor }
                    HintLabel { text: qsTr("OCP 开路静置、Wait 等待缓冲阶段保持旋转；用来快速混匀电解液") }
                }
            }
            RowLayout {
                Layout.fillWidth: true; spacing: 10
                CompactCheckBox { checked: panelRoot.num("rotRun", true) === true; onToggled: panelRoot.patch({ rotRun: checked }) }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 2
                    Label { text: qsTr("运行期间旋转"); font.pixelSize: 14; color: panelRoot.fgColor }
                    HintLabel { text: qsTr("CV、LSV、i-t、极化等主体电化学测试扫描过程全程旋转") }
                }
            }
            RowLayout {
                Layout.fillWidth: true; spacing: 10
                CompactCheckBox { checked: panelRoot.num("rotInterval", true) === true; onToggled: panelRoot.patch({ rotInterval: checked }) }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 2
                    Label { text: qsTr("实验间隔旋转"); font.pixelSize: 14; color: panelRoot.fgColor }
                    HintLabel { text: qsTr("同序列内两段实验方法中间的空档间隙持续旋转；避免间隙时间界面浓度分层、气泡堆积") }
                }
            }
        }
    }
}
