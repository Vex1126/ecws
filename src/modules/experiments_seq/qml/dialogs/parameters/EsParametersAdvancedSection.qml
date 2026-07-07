import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.ExperimentsSeq 1.0

ColumnLayout {
    id: root
    property var host

    EsParametersSectionBlock {
        host: root.host
        title: qsTr("高级参数设置")
        iconName: "settings"

        EsParametersInnerCard {
            host: root.host
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                EsFormCompactCheckBox {
                    host: root.host
                    checked: host.parameters.dataSmoothing === true
                    onToggled: host.patchParameters({ dataSmoothing: checked })
                }
                Label {
                    Layout.fillWidth: true
                    text: qsTr("启用数据平滑")
                    font.pixelSize: 14
                    font.weight: Font.Medium
                    color: host.fgColor
                }
            }
            ColumnLayout {
                visible: host.parameters.dataSmoothing === true
                Layout.fillWidth: true
                spacing: 8
                Label { text: qsTr("平滑点数"); font.pixelSize: 14; color: host.fgColor }
                ComboBox {
                    Layout.fillWidth: true
                    model: [
                        { t: qsTr("3 点平滑"), v: 3 },
                        { t: qsTr("5 点平滑"), v: 5 },
                        { t: qsTr("7 点平滑"), v: 7 },
                        { t: qsTr("9 点平滑"), v: 9 }
                    ]
                    textRole: "t"
                    valueRole: "v"
                    currentIndex: Math.max(0, [3, 5, 7, 9].indexOf(host.parameters.smoothingPoints || 5))
                    onActivated: host.patchParameters({ smoothingPoints: currentValue })
                }
            }
        }

        EsParametersInnerCard {
            host: root.host
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                EsFormCompactCheckBox {
                    host: root.host
                    checked: host.parameters.autoSave !== false
                    onToggled: host.patchParameters({ autoSave: checked })
                }
                Label {
                    Layout.fillWidth: true
                    text: qsTr("启用自动保存")
                    font.pixelSize: 14
                    font.weight: Font.Medium
                    color: host.fgColor
                }
            }
            ColumnLayout {
                visible: host.parameters.autoSave !== false
                Layout.fillWidth: true
                spacing: 8
                Label { text: qsTr("保存间隔 (秒)"); font.pixelSize: 14; color: host.fgColor }
                ComboBox {
                    Layout.fillWidth: true
                    model: [
                        { t: qsTr("60 秒"), v: 60 },
                        { t: qsTr("120 秒"), v: 120 },
                        { t: qsTr("300 秒 (5 分钟)"), v: 300 },
                        { t: qsTr("600 秒 (10 分钟)"), v: 600 }
                    ]
                    textRole: "t"
                    valueRole: "v"
                    currentIndex: Math.max(0, [60, 120, 300, 600].indexOf(host.parameters.saveInterval || 300))
                    onActivated: host.patchParameters({ saveInterval: currentValue })
                }
            }
        }

        EsParametersInnerCard {
            host: root.host
            Label { text: qsTr("数据存储格式"); font.pixelSize: 14; color: host.fgColor }
            ComboBox {
                Layout.fillWidth: true
                model: [
                    { t: qsTr("二进制格式 (.bin)"), v: "bin" },
                    { t: qsTr("文本格式 (.txt)"), v: "txt" },
                    { t: qsTr("CSV 格式 (.csv)"), v: "csv" },
                    { t: qsTr("HDF5 格式 (.hdf5)"), v: "hdf5" }
                ]
                textRole: "t"
                valueRole: "v"
                currentIndex: Math.max(0, ["bin", "txt", "csv", "hdf5"].indexOf(host.parameters.dataFormat || "bin"))
                onActivated: host.patchParameters({ dataFormat: currentValue })
            }
        }
    }
}
