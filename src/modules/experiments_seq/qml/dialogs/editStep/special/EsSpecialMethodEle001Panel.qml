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
        text: qsTr("电化学抛光、氧化还原活化或清洁扫描，提升电极表面响应稳定性。")
        font.pixelSize: 13
    }

    EsFormSectionCard {
        host: root.host
        title: qsTr("第 1 步")
        RowLayout {
            Layout.fillWidth: true; spacing: 16
            EsFormNumField {
                host: root.host
                Layout.fillWidth: true; Layout.preferredWidth: 0
                label: qsTr("电压 (V)"); hint: qsTr("正电位阳极清洁氧化，负电位阴极还原活化。数值范围：-10 ~ +10 V")
                unit: "V"; configKey: "step1V"; defaultValue: 5; minimumValue: -10; maximumValue: 10; isFloat: true
            }
            EsFormNumField {
                host: root.host
                Layout.fillWidth: true; Layout.preferredWidth: 0
                label: qsTr("时间 (s)"); hint: qsTr("维持本段电压的持续时长，到时间自动跳转第二步。数值范围：1 ~ 9999 s")
                unit: "s"; configKey: "step1T"; defaultValue: 5; minimumValue: 1; maximumValue: 9999
            }
        }
    }
    EsFormSectionCard {
        host: root.host
        title: qsTr("第 2 步")
        RowLayout {
            Layout.fillWidth: true; spacing: 16
            EsFormNumField {
                host: root.host
                Layout.fillWidth: true; Layout.preferredWidth: 0
                label: qsTr("电压 (V)"); hint: qsTr("第二段极化电位，可切换正负、升降电压梯度清洁。数值范围：-10 ~ +10 V")
                unit: "V"; configKey: "step2V"; defaultValue: 8; minimumValue: -10; maximumValue: 10; isFloat: true
            }
            EsFormNumField {
                host: root.host
                Layout.fillWidth: true; Layout.preferredWidth: 0
                label: qsTr("时间 (s)"); hint: qsTr("第二段恒压保持时长，结束自动跳转第三步。数值范围：1 ~ 9999 s")
                unit: "s"; configKey: "step2T"; defaultValue: 8; minimumValue: 1; maximumValue: 9999
            }
        }
    }
    EsFormSectionCard {
        host: root.host
        title: qsTr("第 3 步")
        RowLayout {
            Layout.fillWidth: true; spacing: 16
            EsFormNumField {
                host: root.host
                Layout.fillWidth: true; Layout.preferredWidth: 0
                label: qsTr("电压 (V)"); hint: qsTr("第三段收尾极化电位，梯度加高 / 反向抛光。数值范围：-10 ~ +10 V")
                unit: "V"; configKey: "step3V"; defaultValue: 10; minimumValue: -10; maximumValue: 10; isFloat: true
            }
            EsFormNumField {
                host: root.host
                Layout.fillWidth: true; Layout.preferredWidth: 0
                label: qsTr("时间 (s)"); hint: qsTr("第三段恒压保持时长，全部三步跑完即结束预处理工序。数值范围：1 ~ 9999 s")
                unit: "s"; configKey: "step3T"; defaultValue: 10; minimumValue: 1; maximumValue: 9999
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true; spacing: 10
        EsFormCompactCheckBox {
            host: root.host
            checked: host.num("stirring", true) === true
            onToggled: host.patchConfig({ stirring: checked })
        }
        ColumnLayout {
            Layout.fillWidth: true; spacing: 2
            Label { text: qsTr("搅拌开启"); font.pixelSize: 14; color: host.fgColor }
            EsFormHintLabel { host: root.host; text: qsTr("仅外接搅拌器硬件时生效；预处理加压全程同步搅拌电解液，冲走电极表面剥离的杂质、气泡，提升清洁效果；无搅拌硬件时勾选无效") }
        }
    }
}
