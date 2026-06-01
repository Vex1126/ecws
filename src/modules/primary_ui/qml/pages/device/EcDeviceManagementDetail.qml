import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

Item {
    id: root

    property var devices: []
    property string selectedDeviceId: ""
    property string activeDeviceId: ""
    property bool locked: false

    readonly property var selectedDevice: {
        for (var i = 0; i < devices.length; ++i) {
            if (String(devices[i].id) === selectedDeviceId)
                return devices[i]
        }
        return devices.length > 0 ? devices[0] : ({})
    }

    readonly property bool selectedActivated: String(selectedDevice.id || "") === activeDeviceId

    Column {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 16

        RowLayout {
            width: parent.width
            spacing: 8

            Column {
                Layout.fillWidth: true
                spacing: 4
                Label {
                    text: qsTr("设备详情")
                    font.pixelSize: 18
                    font.weight: Font.Medium
                    color: Theme.textPrimary
                }
                Label {
                    text: String(root.selectedDevice.name || "-") + " - " + String(root.selectedDevice.id || "-")
                    font.pixelSize: 14
                    color: Theme.textSecondary
                }
            }

            Rectangle {
                visible: root.selectedActivated
                radius: 8
                border.width: 1
                border.color: "#93C5FD"
                color: "#EFF6FF"
                implicitWidth: 130
                implicitHeight: 34
                Row {
                    anchors.centerIn: parent
                    spacing: 6
                    SVG {
                        width: 16
                        height: 16
                        iconName: "checkCircle"
                        iconColor: Theme.inesaPrimaryBlue
                        strokeWidth: 1.5
                    }
                    Label {
                        text: qsTr("当前激活设备")
                        font.pixelSize: 13
                        color: Theme.inesaPrimaryBlue
                    }
                }
            }
        }

        RowLayout {
            width: parent.width
            spacing: 8

            function _btn(icon, text, bg, fg) {
                return null
            }

            Repeater {
                model: [
                    { icon: String(root.selectedDevice.status) === "online" ? "power" : "power", text: String(root.selectedDevice.status) === "online" ? qsTr("断开设备") : qsTr("连接设备"), fill: String(root.selectedDevice.status) === "online" ? "#F59E0B" : Theme.inesaPrimaryBlue, fg: "#FFFFFF" },
                    { icon: "gear", text: qsTr("设备配置"), fill: "#FFFFFF", fg: Theme.textPrimary, border: Theme.borderColor },
                    { icon: "refresh", text: qsTr("刷新状态"), fill: "#FFFFFF", fg: Theme.textPrimary, border: Theme.borderColor }
                ]

                delegate: Rectangle {
                    required property var modelData
                    radius: 8
                    border.width: modelData.border ? 1 : 0
                    border.color: modelData.border || "transparent"
                    color: modelData.fill
                    implicitHeight: 34
                    implicitWidth: 106

                    Row {
                        anchors.centerIn: parent
                        spacing: 6
                        SVG {
                            width: 14
                            height: 14
                            iconName: modelData.icon
                            iconColor: modelData.fg
                            strokeWidth: 1.5
                        }
                        Label {
                            text: modelData.text
                            font.pixelSize: 13
                            color: modelData.fg
                        }
                    }
                }
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                radius: 8
                border.width: 1
                border.color: "#FCA5A5"
                color: "#FFF1F2"
                implicitHeight: 34
                implicitWidth: 92

                Row {
                    anchors.centerIn: parent
                    spacing: 6
                    SVG {
                        width: 14
                        height: 14
                        iconName: "trash"
                        iconColor: "#DC2626"
                        strokeWidth: 1.5
                    }
                    Label {
                        text: qsTr("删除设备")
                        font.pixelSize: 13
                        color: "#DC2626"
                    }
                }
            }
        }

        GridLayout {
            width: parent.width
            columns: 2
            columnSpacing: 16
            rowSpacing: 16

            EcDeviceSectionCard {
                Layout.fillWidth: true
                title: qsTr("基本信息")
                iconName: "gear"
                iconColor: Theme.inesaPrimaryBlue

                Column {
                    width: parent.width
                    spacing: 0

                    Repeater {
                        model: [
                            { k: qsTr("设备名称"), v: String(root.selectedDevice.name || "-") },
                            { k: qsTr("设备型号"), v: String(root.selectedDevice.model || "-") },
                            { k: qsTr("设备序列号"), v: String(root.selectedDevice.id || "-") },
                            { k: qsTr("连接方式"), v: String(root.selectedDevice.connection) === "network" ? qsTr("网络连接") : "USB" },
                            { k: qsTr("IP地址"), v: String(root.selectedDevice.ip || "-") },
                            { k: qsTr("固件版本"), v: String(root.selectedDevice.firmware || "-") },
                            { k: qsTr("最后连接"), v: String(root.selectedDevice.lastConnect || "-") }
                        ]
                        delegate: RowLayout {
                            required property var modelData
                            width: parent.width
                            height: 32
                            Label {
                                text: modelData.k
                                font.pixelSize: 13
                                color: Theme.textSecondary
                            }
                            Item { Layout.fillWidth: true }
                            Label {
                                text: modelData.v
                                font.pixelSize: 13
                                color: Theme.textPrimary
                                font.weight: Font.Medium
                            }
                        }
                    }
                }
            }

            EcDeviceSectionCard {
                Layout.fillWidth: true
                title: qsTr("通道状态")
                iconName: "zap"
                iconColor: "#06B6D4"

                GridLayout {
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8
                    width: parent.width

                    Repeater {
                        model: Number(root.selectedDevice.channels || 0)
                        delegate: Rectangle {
                            required property int index
                            readonly property bool running: index < Number(root.selectedDevice.activeChannels || 0)
                            width: (parent.width - 8) / 2
                            height: 46
                            radius: 6
                            border.width: 1
                            border.color: "#E2E8F0"
                            color: running ? "#ECFEFF" : "#F8FAFC"

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                Label {
                                    Layout.fillWidth: true
                                    text: "CH-" + String(index + 1).padStart(2, "0")
                                    font.pixelSize: 12
                                    color: Theme.textPrimary
                                }
                                Rectangle {
                                    Layout.preferredWidth: 6
                                    Layout.preferredHeight: 6
                                    radius: 3
                                    color: running ? "#06B6D4" : Theme.textDisabled
                                }
                            }
                        }
                    }
                }
            }

            EcDeviceSectionCard {
                Layout.fillWidth: true
                title: qsTr("设备状态")
                iconName: "activity"
                iconColor: Theme.successColor

                Column {
                    width: parent.width
                    spacing: 0

                    Repeater {
                        model: [
                            { k: qsTr("运行状态"), v: String(root.selectedDevice.status) === "online" ? qsTr("正常运行") : qsTr("离线") },
                            { k: qsTr("总通道数"), v: String(root.selectedDevice.channels || 0) },
                            { k: qsTr("活动通道"), v: String(root.selectedDevice.activeChannels || 0) },
                            { k: qsTr("空闲通道"), v: String(Math.max(0, Number(root.selectedDevice.channels || 0) - Number(root.selectedDevice.activeChannels || 0))) },
                            { k: qsTr("设备温度"), v: "42.5 °C" },
                            { k: qsTr("运行时间"), v: qsTr("3小时28分钟") }
                        ]
                        delegate: RowLayout {
                            required property var modelData
                            width: parent.width
                            height: 32
                            Label {
                                text: modelData.k
                                font.pixelSize: 13
                                color: Theme.textSecondary
                            }
                            Item { Layout.fillWidth: true }
                            Label {
                                text: modelData.v
                                font.pixelSize: 13
                                color: Theme.textPrimary
                                font.weight: Font.Medium
                            }
                        }
                    }
                }
            }

            EcDeviceSectionCard {
                Layout.fillWidth: true
                title: qsTr("实验统计")
                iconName: "barChart3"
                iconColor: Theme.inesaPrimaryBlue

                Column {
                    width: parent.width
                    spacing: 0

                    Repeater {
                        model: [
                            { k: qsTr("今日实验"), v: qsTr("8 次") },
                            { k: qsTr("本周实验"), v: qsTr("45 次") },
                            { k: qsTr("本月实验"), v: qsTr("187 次") },
                            { k: qsTr("总实验数"), v: qsTr("1,245 次") },
                            { k: qsTr("成功率"), v: "98.7%" },
                            { k: qsTr("累计运行时长"), v: qsTr("2,156 小时") }
                        ]
                        delegate: RowLayout {
                            required property var modelData
                            width: parent.width
                            height: 32
                            Label {
                                text: modelData.k
                                font.pixelSize: 13
                                color: Theme.textSecondary
                            }
                            Item { Layout.fillWidth: true }
                            Label {
                                text: modelData.v
                                font.pixelSize: 13
                                color: modelData.k === qsTr("成功率") ? Theme.successColor : Theme.textPrimary
                                font.weight: Font.Medium
                            }
                        }
                    }
                }
            }
        }
    }
}
