import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Ms.ExperimentsSeq 1.0

ColumnLayout {
    id: root
    property var host

    EsParametersSectionBlock {
        host: root.host
        title: qsTr("电解池特性参数")
        iconName: "flaskConical"

        EsParametersInnerCard {
            host: root.host
            Label {
                text: qsTr("体系")
                font.pixelSize: 13
                color: "#991D2129"
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 32
                RowLayout {
                    spacing: 8
                    EsFormCompactRadio {
                        host: root.host
                        alignWithLabelTop: false
                        checked: host.parameters.electrodeSystem === "3-electrode"
                        onClicked: host.patchParameters({ electrodeSystem: "3-electrode" })
                    }
                    Label { text: qsTr("三电极体系"); font.pixelSize: 14; color: host.fgColor }
                }
                RowLayout {
                    spacing: 8
                    EsFormCompactRadio {
                        host: root.host
                        alignWithLabelTop: false
                        checked: host.parameters.electrodeSystem === "4-electrode"
                        onClicked: host.patchParameters({ electrodeSystem: "4-electrode" })
                    }
                    Label { text: qsTr("四电极体系"); font.pixelSize: 14; color: host.fgColor }
                }
            }
            Label {
                visible: host.parameters.electrodeSystem === "4-electrode"
                Layout.fillWidth: true
                text: qsTr("勾选四电极体系可将恒电位器设置为4电极模式。第4个电极用于感应由于电极夹、连接器、继电器和电路板轨迹的接触电阻而引起的电压降，可消除接触电阻的影响，使低阻抗电池测量成为可能。")
                font.pixelSize: 12
                color: host.mutedColor
                wrapMode: Text.WordWrap
            }
        }

        EsParametersInnerCard {
            host: root.host
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                EsFormCompactCheckBox {
                    host: root.host
                    checked: host.parameters.useInternalCircuit === true
                    onToggled: host.patchParameters({ useInternalCircuit: checked })
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Label {
                        text: qsTr("使用内部模拟电路进行测试")
                        font.pixelSize: 14
                        font.weight: Font.Medium
                        color: host.fgColor
                    }
                    Label {
                        Layout.fillWidth: true
                        text: qsTr("选中此框，用仪器内部虚拟电池（内置1kΩ电阻）代替外部电池运行实验，对测试仪器很有用")
                        font.pixelSize: 12
                        color: host.mutedColor
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }
}
