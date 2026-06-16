import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Ms.ExperimentsSeq 1.0

ColumnLayout {
    id: root
    property var host

    Layout.fillWidth: true
    spacing: 16

    readonly property var filtersPe: ["自动", "无", "150 kHz", "15 kHz", "1500 Hz", "150 Hz", "15 Hz", "1.5 Hz"]
    readonly property var filtersI: ["自动", "无", "32 kHz", "3200 Hz", "320 Hz", "32 Hz", "3.2 Hz", "0.32 Hz", "0.032 Hz"]

    EsFormHintLabel {
        host: root.host
        text: qsTr("在开路条件下监测电极电位，待电位稳定后进入下一步骤。")
        font.pixelSize: 13
    }

    EsFormSectionCard {
        host: root.host
        title: qsTr("稳定判定")
        RowLayout {
            Layout.fillWidth: true
            spacing: 16
            EsFormNumField {
                host: root.host
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                label: qsTr("电位稳定阈值"); hint: qsTr("判稳窗口内波动小于该值即视为平衡")
                unit: "mV"; configKey: "stabilityThreshold"; defaultValue: 1
                minimumValue: 0.001; maximumValue: 100; isFloat: true
            }
            EsFormNumField {
                host: root.host
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                label: qsTr("稳定观测时长"); hint: qsTr("电位持续稳定的连续时长才算平衡")
                unit: "s"; configKey: "stabilityDuration"; defaultValue: 30
                minimumValue: 1; maximumValue: 86400
            }
        }
        EsFormNumField {
            host: root.host
            label: qsTr("最长静置时间"); hint: qsTr("兜底保护：到达该时间强制终止，防止无限待机")
            unit: "s"; configKey: "maxDuration"; defaultValue: 1800
            minimumValue: 1; maximumValue: 100000
        }
    }

    EsFormSectionCard {
        host: root.host
        title: qsTr("硬件模拟滤波")
        EsFormSelectField {
            host: root.host
            label: qsTr("电位滤波"); subLabel: qsTr("(Potential Filter)")
            configKey: "filterPotential"; options: root.filtersPe
        }
        EsFormSelectField {
            host: root.host
            label: qsTr("电流转换滤波"); subLabel: qsTr("(i/E Conv Filter)")
            configKey: "filterCurrent"; options: root.filtersI
        }
        EsFormSelectField {
            host: root.host
            label: qsTr("信号滤波"); subLabel: qsTr("(Signal Filter)")
            configKey: "filterSignal"; options: root.filtersPe
        }
        EsFormHintLabel {
            host: root.host
            text: qsTr("长时 OCP 建议手动切低频（0.15 Hz / 1.5 Hz）以压制基线漂移噪声")
        }
    }
}
