import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.PrimaryUI 1.0

Item {
    id: root

    signal featureAction(string actionId)

    readonly property var devices: [
        { id: "DJS-660E-01", name: qsTr("INESA 电化学工作站"), model: "DJS-660E", status: "online", ip: "192.168.1.100", connection: "network", channels: 16, activeChannels: 5, firmware: "V3.1.0", lastConnect: "2026-04-30 14:32:15", isVirtual: false },
        { id: "DJS-630-01", name: qsTr("INESA 电化学工作站"), model: "DJS-630", status: "online", ip: "192.168.1.101", connection: "network", channels: 1, activeChannels: 0, firmware: "V3.0.2", lastConnect: "2026-04-30 14:30:08", isVirtual: false },
        { id: "DJS-660-01", name: qsTr("INESA 电化学工作站"), model: "DJS-660", status: "offline", ip: "192.168.1.102", connection: "network", channels: 8, activeChannels: 0, firmware: "V2.8.5", lastConnect: "2026-04-29 18:45:22", isVirtual: false },
        { id: "DJS-660E-02", name: qsTr("虚拟设备"), model: "DJS-660E", status: "online", ip: "192.168.1.104", connection: "network", channels: 16, activeChannels: 0, firmware: "V3.1.0", lastConnect: "2026-04-30 14:28:00", isVirtual: true }
    ]

    property string selectedDeviceId: "DJS-660E-01"
    property string activeDeviceId: "DJS-660E-01"
    readonly property bool locked: {
        for (var i = 0; i < devices.length; ++i) {
            if (Number(devices[i].activeChannels || 0) > 0)
                return true
        }
        return false
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        EcDeviceManagementSidebar {
            Layout.preferredWidth: 318
            Layout.fillHeight: true
            devices: root.devices
            selectedDeviceId: root.selectedDeviceId
            activeDeviceId: root.activeDeviceId
            locked: root.locked
            onDeviceSelected: function(deviceId) { root.selectedDeviceId = deviceId }
            onActiveToggleRequested: function(deviceId) {
                if (root.activeDeviceId === deviceId)
                    root.activeDeviceId = ""
                else
                    root.activeDeviceId = deviceId
            }
            onAddDeviceRequested: root.featureAction("mgmt_config_add_device")
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: Theme.inesaHomeContentBg

            Flickable {
                anchors.fill: parent
                clip: true
                contentWidth: width
                contentHeight: detailPanel.implicitHeight + 24

                EcDeviceManagementDetail {
                    id: detailPanel
                    width: parent.width
                    devices: root.devices
                    selectedDeviceId: root.selectedDeviceId
                    activeDeviceId: root.activeDeviceId
                    locked: root.locked
                }
            }
        }
    }
}
