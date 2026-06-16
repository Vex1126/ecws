import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Ms.ExperimentsSeq 1.0

ColumnLayout {
    id: root
    property var host

    Layout.fillWidth: true
    spacing: 16

    EsFormHintLabel {
        host: root.host
        text: qsTr("执行阶跃脉冲扫描，自动测定溶液电阻 Rs、RC 常数，并按设定比例施加欧姆补偿。")
        font.pixelSize: 13
    }

    EsFormSectionCard {
        host: root.host
        title: qsTr("测试参数")
        EsFormNumField {
            host: root.host
            label: qsTr("测试电位 (V)"); hint: qsTr("无电化学反应的平衡电位，范围 -10 ~ +10 V")
            unit: "V"; configKey: "testE"; defaultValue: 0; minimumValue: -10; maximumValue: 10; isFloat: true
            fieldEnabled: !host.num("testEAuto", false)
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            EsFormCompactCheckBox {
                host: root.host
                checked: host.num("testEAuto", false) === true
                onToggled: host.patchConfig({ testEAuto: checked })
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Label { text: qsTr("自动获取上一步骤 OCP 值"); font.pixelSize: 14; color: host.fgColor }
                EsFormHintLabel { host: root.host; text: qsTr("当上一步骤开启了 OCP 测量，测量结果将自动作为本步骤的测试电位（输入框置灰）") }
            }
        }
        EsFormNumField {
            host: root.host
            label: qsTr("阶跃振幅 (V)"); hint: qsTr("施加微小电位扰动脉冲，用来采集电流响应计算溶液电阻。数值范围：0.01 V ~ 0.25 V")
            unit: "V"; configKey: "stepAmp"; defaultValue: 0.05; minimumValue: 0.01; maximumValue: 0.25; isFloat: true
        }
        EsFormNumField {
            host: root.host
            label: qsTr("补偿比例 (%)"); hint: qsTr("实际投入补偿的溶液电阻占测得总阻值的百分比。数值范围：0% ~ 200%")
            unit: "%"; configKey: "compensationPct"; defaultValue: 85; minimumValue: 0; maximumValue: 200
        }
        EsFormNumField {
            host: root.host
            label: qsTr("过冲 (%)"); hint: qsTr("系统稳定判定阈值，限制正反馈强度，防止恒电位仪自激振荡。数值范围：0% ~ 100%")
            unit: "%"; configKey: "overshoot"; defaultValue: 2; minimumValue: 0; maximumValue: 100; isFloat: true
        }
    }

    EsFormSectionCard {
        host: root.host
        title: qsTr("启动控制")
        Label { text: qsTr("iR 降补偿生效范围"); font.pixelSize: 14; color: host.fgColor }
        RowLayout {
            spacing: 10
            EsFormCompactRadio { host: root.host; checked: host.num("scope", "once") === "once"; onClicked: host.patchConfig({ scope: "once" }) }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                Label { text: qsTr("单次"); font.pixelSize: 14; color: host.fgColor }
                EsFormHintLabel { host: root.host; text: qsTr("仅下一段步骤启用，步骤结束自动关闭") }
            }
        }
        RowLayout {
            spacing: 10
            EsFormCompactRadio { host: root.host; checked: host.num("scope", "once") === "always"; onClicked: host.patchConfig({ scope: "always" }) }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                Label { text: qsTr("始终"); font.pixelSize: 14; color: host.fgColor }
                EsFormHintLabel { host: root.host; text: qsTr("整条实验序列全程持续开启") }
            }
        }
        RowLayout {
            spacing: 10
            EsFormCompactRadio { host: root.host; checked: host.num("scope", "once") === "measure_only"; onClicked: host.patchConfig({ scope: "measure_only" }) }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                Label { text: qsTr("仅测量不补偿"); font.pixelSize: 14; color: host.fgColor }
                EsFormHintLabel { host: root.host; text: qsTr("只记录 Rs 数据，不应用补偿") }
            }
        }
        Label { text: qsTr("iR 降补偿运算模式"); font.pixelSize: 14; color: host.fgColor; Layout.topMargin: 8 }
        RowLayout {
            spacing: 10
            EsFormCompactRadio { host: root.host; checked: host.num("calcMode", "auto") === "auto"; onClicked: host.patchConfig({ calcMode: "auto" }) }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                Label { text: qsTr("自动"); font.pixelSize: 14; color: host.fgColor }
                EsFormHintLabel { host: root.host; text: qsTr("使用实测的溶液电阻 Rs") }
            }
        }
        RowLayout {
            spacing: 10
            EsFormCompactRadio { host: root.host; checked: host.num("calcMode", "auto") === "manual"; onClicked: host.patchConfig({ calcMode: "manual" }) }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                Label { text: qsTr("手动"); font.pixelSize: 14; color: host.fgColor }
                EsFormHintLabel { host: root.host; text: qsTr("使用手动输入的溶液电阻 Rs，适用于已知稳定阻值的体系") }
            }
        }
        EsFormNumField {
            host: root.host
            visible: host.num("calcMode", "auto") === "manual"
            label: qsTr("手动 Rs"); unit: "Ω"; configKey: "manualRs"
            defaultValue: 10; minimumValue: 0; maximumValue: 999999; isFloat: true
        }
    }

    EsFormSectionCard {
        host: root.host
        title: qsTr("判定拦截")
        RowLayout {
            Layout.fillWidth: true
            spacing: 16
            EsFormNumField {
                host: root.host
                Layout.fillWidth: true; Layout.preferredWidth: 0
                label: qsTr("Rs 下限"); unit: "Ω"; configKey: "rsMin"
                defaultValue: 0.5; minimumValue: 0; maximumValue: 999999; isFloat: true
            }
            EsFormNumField {
                host: root.host
                Layout.fillWidth: true; Layout.preferredWidth: 0
                label: qsTr("Rs 上限"); hint: qsTr("实测 Rs 超过区间时，触发失败保护动作")
                unit: "Ω"; configKey: "rsMax"; defaultValue: 50; minimumValue: 0; maximumValue: 999999
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            EsFormCompactCheckBox {
                host: root.host
                checked: host.num("oscillationCheck", true) === true
                onToggled: host.patchConfig({ oscillationCheck: checked })
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                Label { text: qsTr("启用稳定性振荡判定拦截"); font.pixelSize: 14; color: host.fgColor }
                EsFormHintLabel { host: root.host; text: qsTr("波形无持续阻尼振荡，过冲峰值不超过设定的过冲阈值。否则，触发失败保护动作") }
            }
        }
        Label { text: qsTr("失败后保护动作"); font.pixelSize: 14; color: host.fgColor; Layout.topMargin: 8 }
        RowLayout {
            spacing: 10
            EsFormCompactRadio { host: root.host; checked: host.num("failAction", "abort") === "abort"; onClicked: host.patchConfig({ failAction: "abort" }) }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                Label { text: qsTr("终止序列"); font.pixelSize: 14; color: host.fgColor }
                EsFormHintLabel { host: root.host; text: qsTr("弹窗提示补偿不合格，序列终止，等待人工排查") }
            }
        }
        RowLayout {
            spacing: 10
            EsFormCompactRadio { host: root.host; checked: host.num("failAction", "abort") === "skip"; onClicked: host.patchConfig({ failAction: "skip" }) }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                Label { text: qsTr("关闭补偿"); font.pixelSize: 14; color: host.fgColor }
                EsFormHintLabel { host: root.host; text: qsTr("关闭补偿，后续步骤继续执行，日志标注\"补偿失效\"") }
            }
        }
        RowLayout {
            spacing: 10
            EsFormCompactRadio { host: root.host; checked: host.num("failAction", "abort") === "retry"; onClicked: host.patchConfig({ failAction: "retry" }) }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                Label { text: qsTr("重试机制"); font.pixelSize: 14; color: host.fgColor }
                EsFormHintLabel { host: root.host; text: qsTr("自动重复测试 2 次，仍不合格则终止序列") }
            }
        }
    }
}
