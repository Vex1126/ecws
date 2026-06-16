import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.PrimaryUI 1.0

Rectangle {
    id: root
    color: "#FFFFFF"
    radius: Theme.radiusMedium
    border.width: 1
    border.color: "#DCE3EB"
    property int panelPadding: 20
    property int panelSpacing: 12
    property int cardHeight: 132
    property int headerHeight: 24
    property int emptyStateHeight: 20
    readonly property int itemCount: displayDevices.length
    implicitHeight: panelPadding * 2 + headerHeight
                    + (itemCount > 0
                       ? itemCount * (cardHeight + panelSpacing)
                       : panelSpacing + emptyStateHeight)

    signal actionTriggered(string actionId)
    property var devices: []

    readonly property var mockDevices: [
        { id: "CHI-760E-01", name: qsTr("INESA 电化学工作站"), model: "CHI-760E", status: "online", ip: "192.168.1.100", connection: "network", channels: 8, activeChannels: 3 },
        { id: "CHI-760E-02", name: qsTr("HPLC 电化学检测器"), model: "CHI-760E", status: "online", ip: "192.168.1.101", connection: "network", channels: 8, activeChannels: 0 },
        { id: "CHI-660E-01", name: qsTr("便携式电化学分析仪"), model: "CHI-660E", status: "offline", ip: "192.168.1.102", connection: "usb", channels: 4, activeChannels: 0 }
    ]

    readonly property var displayDevices: {
        if (!devices || devices.length === 0)
            return mockDevices
        var rows = []
        for (var i = 0; i < devices.length; ++i) {
            var r = devices[i] || {}
            rows.push({
                id: String(r.id || r.serial_number || ("DEV-" + (i + 1))),
                name: String(r.name || r.device_name || qsTr("设备")),
                model: String(r.model || r.device_model || "CHI-760E"),
                status: String(r.status || "offline"),
                ip: String(r.ip || r.ip_address || "-"),
                connection: String(r.connection || r.connection_type || "network"),
                channels: Number(r.channels || r.channel_count || 0),
                activeChannels: Number(r.activeChannels || r.active_channels || 0)
            })
        }
        return rows
    }

    readonly property int onlineCount: {
        var count = 0
        for (var i = 0; i < displayDevices.length; ++i) {
            if (String(displayDevices[i].status) === "online")
                count++
        }
        return count
    }
    readonly property int offlineCount: Math.max(0, displayDevices.length - onlineCount)

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            SVG {
                Layout.preferredWidth: 20
                Layout.preferredHeight: 20
                iconName: "database"
                iconColor: Theme.inesaPrimaryBlue
                strokeWidth: 1.5
            }
            Label {
                Layout.fillWidth: true
                text: qsTr("设备状态")
                font.pixelSize: 16
                font.weight: Font.Medium
                color: Theme.textPrimary
            }
            RowLayout {
                spacing: 16
                RowLayout {
                    spacing: 6
                    Rectangle {
                        Layout.preferredWidth: 8
                        Layout.preferredHeight: 8
                        radius: 4
                        color: Theme.successColor
                    }
                    Label {
                        text: qsTr("在线")
                        font.pixelSize: 12
                        color: Theme.textSecondary
                    }
                    Label {
                        text: String(root.onlineCount)
                        font.pixelSize: 12
                        color: Theme.textPrimary
                        font.weight: Font.Medium
                    }
                }
                RowLayout {
                    spacing: 6
                    Rectangle {
                        Layout.preferredWidth: 8
                        Layout.preferredHeight: 8
                        radius: 4
                        color: Theme.textDisabled
                    }
                    Label {
                        text: qsTr("离线")
                        font.pixelSize: 12
                        color: Theme.textSecondary
                    }
                    Label {
                        text: String(root.offlineCount)
                        font.pixelSize: 12
                        color: Theme.textPrimary
                        font.weight: Font.Medium
                    }
                }
            }
        }

        Repeater {
            model: root.displayDevices
            delegate: Rectangle {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredHeight: 132
                radius: 8
                color: "#F7FAFD"
                border.width: 1
                border.color: deviceMouse.containsMouse ? "#8CB6E9" : "#E2E8F0"

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10
                                Rectangle {
                                    Layout.preferredWidth: 34
                                    Layout.preferredHeight: 34
                                    radius: 8
                                    color: String(modelData.status) === "online" ? "#ECFDF3" : "#F1F5F9"
                                    SVG {
                                        anchors.centerIn: parent
                                        width: 18
                                        height: 18
                                        iconName: String(modelData.status) === "online" ? "wifi" : "wifiOff"
                                        iconColor: String(modelData.status) === "online" ? Theme.successColor : Theme.textSecondary
                                        strokeWidth: 1.5
                                    }
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Label {
                                            Layout.fillWidth: true
                                            text: String(modelData.name || "-")
                                            font.pixelSize: 14
                                            font.weight: Font.Medium
                                            color: Theme.textPrimary
                                            elide: Text.ElideRight
                                        }
                                        Rectangle {
                                            radius: 4
                                            border.width: 1
                                            border.color: String(modelData.status) === "online" ? "#86EFAC" : "#CBD5E1"
                                            color: String(modelData.status) === "online" ? "#DCFCE7" : "#F1F5F9"
                                            implicitHeight: 20
                                            implicitWidth: 40
                                            Label {
                                                anchors.centerIn: parent
                                                text: String(modelData.status) === "online" ? qsTr("在线") : qsTr("离线")
                                                font.pixelSize: 12
                                                font.weight: Font.Medium
                                                color: String(modelData.status) === "online" ? Theme.successColor : Theme.textSecondary
                                            }
                                        }
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6
                                        Label {
                                            text: String(modelData.id || "-")
                                            font.pixelSize: 12
                                            color: Theme.textSecondary
                                        }
                                        Label {
                                            text: "•"
                                            font.pixelSize: 12
                                            color: Theme.textSecondary
                                        }
                                        Label {
                                            text: String(modelData.model || "-")
                                            font.pixelSize: 12
                                            color: Theme.textSecondary
                                        }
                                    }
                                }
                            }

                            SVG {
                                Layout.preferredWidth: 16
                                Layout.preferredHeight: 16
                                iconName: "moreVertical"
                                iconColor: Theme.textSecondary
                                strokeWidth: 1.5
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 16
                            Repeater {
                                model: [
                                    { k: qsTr("连接方式"), v: String(modelData.connection) === "network" ? qsTr("网络") : "USB", mono: false },
                                    { k: qsTr("IP地址"), v: String(modelData.ip || "-"), mono: true },
                                    { k: qsTr("通道数"), v: String(modelData.channels || 0), mono: false },
                                    { k: qsTr("活动通道"), v: String(modelData.activeChannels || 0), mono: false }
                                ]
                                delegate: Column {
                                    required property var modelData
                                    spacing: 2
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    Label {
                                        text: modelData.k
                                        font.pixelSize: 12
                                        color: Theme.textSecondary
                                    }
                                    Label {
                                        text: modelData.v
                                        font.pixelSize: 14
                                        color: modelData.k === qsTr("活动通道") && Number(modelData.v) > 0 ? "#0EA5E9" : Theme.textPrimary
                                        font.weight: Font.Medium
                                    }
                                }
                            }
                        }
                    }
                }

                MouseArea {
                    id: deviceMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.actionTriggered("mgmt_config")
                }
            }
        }

        Label {
            Layout.fillWidth: true
            visible: root.displayDevices.length === 0
            text: qsTr("暂无设备数据")
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: 12
            color: Theme.textDisabled
        }

    }
}

