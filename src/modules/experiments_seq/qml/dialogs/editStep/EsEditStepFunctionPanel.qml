import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.ExperimentsSeq 1.0

ColumnLayout {
    id: stepColumn
    property var host

    Layout.fillWidth: true
    spacing: 16

    readonly property bool isGalvano: host.num("galvanoMode", false) === true

    EsFormHintLabel {
        host: stepColumn.host
        text: qsTr("阶跃函数，用于生成连续方波信号，适用于电极调节、清洁或其他用途。执行时不会采集或显示数据。")
        font.pixelSize: 13
    }

    EsFormSectionCard {
        host: stepColumn.host
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            EsFormCompactCheckBox {
                host: stepColumn.host
                checked: host.num("galvanoMode", false) === true
                onToggled: host.patchConfig({ galvanoMode: checked })
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Label { text: qsTr("恒电流模式"); font.pixelSize: 14; font.weight: Font.Medium; color: host.fgColor }
                EsFormHintLabel { host: stepColumn.host; text: qsTr("勾选后切换为恒流阶跃（E → I）；取消勾选为恒电位阶跃") }
            }
        }
    }

    EsFormSectionCard {
        host: stepColumn.host
        title: qsTr("起始条件")
        RowLayout {
            Layout.fillWidth: true
            spacing: 16
            EsFormNumField {
                host: stepColumn.host
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                label: qsTr("起始电位 (V)"); hint: qsTr("-10 ~ +10 V，阶跃前稳定输出值")
                unit: "V"; configKey: "initE"; defaultValue: 0; minimumValue: -10; maximumValue: 10; isFloat: true
            }
            EsFormNumField {
                host: stepColumn.host
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                label: qsTr("持续时间 (s)"); hint: qsTr("0 ~ 100000 s，静置后进入阶跃循环")
                unit: "s"; configKey: "initT"; defaultValue: 2; minimumValue: 0; maximumValue: 100000; isFloat: true
            }
        }
    }

    EsFormSectionCard {
        host: stepColumn.host
        title: qsTr("阶跃段 1")
        RowLayout {
            Layout.fillWidth: true
            spacing: 16
            EsFormNumField {
                host: stepColumn.host
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                label: stepColumn.isGalvano ? qsTr("阶跃电流 I1 (A)") : qsTr("阶跃电位 E1 (V)")
                hint: qsTr("-10 ~ +10，第一段阶跃输出值")
                unit: stepColumn.isGalvano ? "A" : "V"
                configKey: "step1Val"; defaultValue: 0.5; minimumValue: -10; maximumValue: 10; isFloat: true
            }
            EsFormNumField {
                host: stepColumn.host
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                label: qsTr("阶跃时间 1 (s)"); hint: qsTr("0.0001 ~ 100000 s")
                unit: "s"; configKey: "step1T"; defaultValue: 1; minimumValue: 0.0001; maximumValue: 100000; isFloat: true
            }
        }
    }

    EsFormSectionCard {
        host: stepColumn.host
        title: qsTr("阶跃段 2")
        RowLayout {
            Layout.fillWidth: true
            spacing: 16
            EsFormNumField {
                host: stepColumn.host
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                label: stepColumn.isGalvano ? qsTr("阶跃电流 I2 (A)") : qsTr("阶跃电位 E2 (V)")
                hint: qsTr("-10 ~ +10，第二段阶跃输出值")
                unit: stepColumn.isGalvano ? "A" : "V"
                configKey: "step2Val"; defaultValue: -0.5; minimumValue: -10; maximumValue: 10; isFloat: true
            }
            EsFormNumField {
                host: stepColumn.host
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                label: qsTr("阶跃时间 2 (s)"); hint: qsTr("0.0001 ~ 100000 s")
                unit: "s"; configKey: "step2T"; defaultValue: 1; minimumValue: 0.0001; maximumValue: 100000; isFloat: true
            }
        }
    }

    EsFormSectionCard {
        host: stepColumn.host
        EsFormNumField {
            host: stepColumn.host
            label: qsTr("阶跃段数"); hint: qsTr("1 ~ 2,000,000,000，E1/I1→E2/I2 为一组完整阶跃段")
            unit: "组"; configKey: "stepCount"; defaultValue: 10; minimumValue: 1; maximumValue: 2000000000
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: logicCol.implicitHeight + 24
        radius: 8
        color: "#0D206DB1"
        border.width: 1
        border.color: "#33206DB1"
        ColumnLayout {
            id: logicCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12
            spacing: 2
            Label { text: qsTr("运行逻辑"); font.pixelSize: 12; font.weight: Font.Medium; color: host.primaryColor }
            Label { text: qsTr("① 稳定在起始电位，持续【持续时间】"); font.pixelSize: 12; color: host.mutedColor }
            Label { text: qsTr("② 循环 N 组阶跃（N = 阶跃段数）"); font.pixelSize: 12; color: host.mutedColor }
            Label { Layout.leftMargin: 12; text: stepColumn.isGalvano ? qsTr("→ 输出 I1，保持阶跃时间 1") : qsTr("→ 输出 E1，保持阶跃时间 1"); font.pixelSize: 12; color: host.mutedColor }
            Label { Layout.leftMargin: 12; text: stepColumn.isGalvano ? qsTr("→ 切换 I2，保持阶跃时间 2") : qsTr("→ 切换 E2，保持阶跃时间 2"); font.pixelSize: 12; color: host.mutedColor }
            Label { text: qsTr("③ 全部段数结束，自动执行下一序列步骤"); font.pixelSize: 12; color: host.mutedColor }
        }
    }
}
