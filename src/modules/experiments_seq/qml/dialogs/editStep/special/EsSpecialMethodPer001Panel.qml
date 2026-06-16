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
        text: qsTr("设定旋转圆盘电极转速，支持启停与分阶段转速控制。")
        font.pixelSize: 13
    }

    EsFormNumField {
        host: root.host
        label: qsTr("转速 (rpm)"); hint: qsTr("设定电极旋转速度，范围 0 ~ 10000 rpm；0 为停止旋转")
        unit: "rpm"; configKey: "rpm"; defaultValue: 1000; minimumValue: 0; maximumValue: 10000
    }
    EsFormHintLabel { host: root.host; text: qsTr("仪器输出 0–10 V 对应 0–10000 rpm 驱动信号；转速越大电解液对流扩散速度越快") }

    EsFormSectionCard {
        host: root.host
        title: qsTr("旋转阶段控制")
        RowLayout {
            Layout.fillWidth: true; spacing: 10
            EsFormCompactCheckBox { host: root.host; checked: host.num("rotDeposition", true) === true; onToggled: host.patchConfig({ rotDeposition: checked }) }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                Label { text: qsTr("沉积时间旋转"); font.pixelSize: 14; color: host.fgColor }
                EsFormHintLabel { host: root.host; text: qsTr("仅溶出伏安、金属电沉积类实验生效；在金属富集沉积阶段持续旋转，带动金属离子均匀吸附到电极表面") }
            }
        }
        RowLayout {
            Layout.fillWidth: true; spacing: 10
            EsFormCompactCheckBox { host: root.host; checked: host.num("rotRest", true) === true; onToggled: host.patchConfig({ rotRest: checked }) }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                Label { text: qsTr("静置时间旋转"); font.pixelSize: 14; color: host.fgColor }
                EsFormHintLabel { host: root.host; text: qsTr("OCP 开路静置、Wait 等待缓冲阶段保持旋转；用来快速混匀电解液") }
            }
        }
        RowLayout {
            Layout.fillWidth: true; spacing: 10
            EsFormCompactCheckBox { host: root.host; checked: host.num("rotRun", true) === true; onToggled: host.patchConfig({ rotRun: checked }) }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                Label { text: qsTr("运行期间旋转"); font.pixelSize: 14; color: host.fgColor }
                EsFormHintLabel { host: root.host; text: qsTr("CV、LSV、i-t、极化等主体电化学测试扫描过程全程旋转") }
            }
        }
        RowLayout {
            Layout.fillWidth: true; spacing: 10
            EsFormCompactCheckBox { host: root.host; checked: host.num("rotInterval", true) === true; onToggled: host.patchConfig({ rotInterval: checked }) }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                Label { text: qsTr("实验间隔旋转"); font.pixelSize: 14; color: host.fgColor }
                EsFormHintLabel { host: root.host; text: qsTr("同序列内两段实验方法中间的空档间隙持续旋转；避免间隙时间界面浓度分层、气泡堆积") }
            }
        }
    }
}
