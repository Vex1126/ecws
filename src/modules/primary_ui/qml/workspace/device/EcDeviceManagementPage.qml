import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.PrimaryUI 1.0

Item {
    id: root

    signal featureAction(string actionId)

    property var devices: []

    property string selectedDeviceId: ""
    property string activeDeviceId: ""
    property var pendingDeleteDevice: null

    readonly property bool locked: {
        for (var i = 0; i < devices.length; ++i) {
            if (Number(devices[i].activeChannels || 0) > 0)
                return true
        }
        return false
    }

    function deviceById(deviceId) {
        for (var i = 0; i < devices.length; ++i) {
            if (String(devices[i].id) === String(deviceId))
                return devices[i]
        }
        return null
    }

    function resolveDefaultSelectedDeviceId() {
        if (devices.length === 0)
            return ""

        if (activeDeviceId.length > 0 && deviceById(activeDeviceId))
            return activeDeviceId

        for (var i = 0; i < devices.length; ++i) {
            if (String(devices[i].status) === "online")
                return String(devices[i].id)
        }

        return String(devices[0].id)
    }

    function applyDefaultSelection() {
        selectedDeviceId = resolveDefaultSelectedDeviceId()
    }

    function reconcileActiveDeviceState() {
        var active = String(activeDeviceId || "").trim()
        if (active.length === 0)
            return

        var device = deviceById(active)
        if (!device || String(device.status) !== "online") {
            activeDeviceId = ""
            persistActiveDevice("")
        }
    }

    function requestActiveToggle(deviceId) {
        if (locked)
            return

        var id = String(deviceId || "").trim()
        if (id.length === 0)
            return

        var device = deviceById(id)
        if (!device || String(device.status) !== "online")
            return

        if (activeDeviceId === id) {
            activeDeviceId = ""
            persistActiveDevice("")
        } else {
            activeDeviceId = id
            persistActiveDevice(id)
        }
    }

    function persistActiveDevice(deviceId) {
        if (typeof EcDeviceManagementStore !== "undefined")
            EcDeviceManagementStore.activeDeviceId = deviceId

        if (typeof databaseManager === "undefined" || !databaseManager)
            return

        if (typeof databaseManager.setEcActiveDeviceSerial === "function")
            databaseManager.setEcActiveDeviceSerial(deviceId)
        else if (typeof databaseManager.setEcActiveDevice === "function")
            databaseManager.setEcActiveDevice(deviceId)
    }

    function syncActiveDeviceFromDatabase() {
        if (typeof databaseManager !== "undefined" && databaseManager
                && typeof databaseManager.queryEcActiveDevice === "function") {
            var active = databaseManager.queryEcActiveDevice()
            if (active && active.visible !== false) {
                var serial = String(active.serial_number || active.device_serial || active.id || "")
                if (serial.length > 0) {
                    activeDeviceId = serial
                    if (typeof EcDeviceManagementStore !== "undefined")
                        EcDeviceManagementStore.activeDeviceId = serial
                    return
                }
            }
        }

        if (typeof EcDeviceManagementStore !== "undefined"
                && EcDeviceManagementStore.activeDeviceId.length > 0
                && deviceById(EcDeviceManagementStore.activeDeviceId)) {
            activeDeviceId = EcDeviceManagementStore.activeDeviceId
        }

        reconcileActiveDeviceState()
    }

    function reloadDevicesFromDatabase() {
        var loaded = []
        if (typeof databaseManager !== "undefined" && databaseManager
                && typeof databaseManager.queryEcManagementDevices === "function") {
            loaded = databaseManager.queryEcManagementDevices()
        } else if (typeof EcDeviceManagementStore !== "undefined") {
            loaded = EcDeviceManagementStore.loadDevicesFromDatabase()
        }

        devices = loaded || []
        reconcileActiveDeviceState()
    }

    function deleteDeviceInDatabase(deviceId) {
        if (typeof databaseManager !== "undefined" && databaseManager
                && typeof databaseManager.deleteEcDevice === "function")
            return databaseManager.deleteEcDevice(deviceId)

        if (typeof EcDeviceManagementStore !== "undefined")
            return EcDeviceManagementStore.deleteDevice(deviceId)

        return true
    }

    function requestDeleteDevice(device) {
        if (!device || Object.keys(device).length === 0)
            return

        pendingDeleteDevice = device
        deleteConfirmDialog.message = qsTr("确认删除[%1%2]？")
                .arg(String(device.name || ""))
                .arg(String(device.model || ""))
        deleteConfirmDialog.open()
    }

    function performDeleteDevice() {
        if (!pendingDeleteDevice)
            return

        var deviceId = String(pendingDeleteDevice.id || "")
        if (deviceId.length === 0) {
            pendingDeleteDevice = null
            return
        }

        if (!deleteDeviceInDatabase(deviceId)) {
            console.warn("[EcDeviceManagement] delete device failed:", deviceId)
            pendingDeleteDevice = null
            return
        }

        pendingDeleteDevice = null
        reloadDevicesFromDatabase()
        syncActiveDeviceFromDatabase()
        applyDefaultSelection()
    }

    function appendDeviceFromDialog(data) {
        var entry
        if (data.isVirtual) {
            entry = {
                id: "VIRT-" + String(devices.length + 1).padStart(2, "0"),
                name: data.name || qsTr("虚拟设备"),
                model: data.model || "DJS-660E",
                status: "online",
                ip: "127.0.0.1",
                connection: "network",
                channels: Number(data.channels || 16),
                activeChannels: 0,
                firmware: "V3.1.0",
                lastConnect: "-",
                isVirtual: true
            }
        } else if (data.device) {
            entry = {
                id: String(data.serialNumber || ("DEV-" + String(devices.length + 1).padStart(2, "0"))),
                name: qsTr("INESA 电化学工作站"),
                model: String(data.device),
                status: "online",
                ip: String(data.address || "-"),
                connection: "network",
                channels: 16,
                activeChannels: 0,
                firmware: "V3.1.0",
                lastConnect: "-",
                isVirtual: false
            }
        } else {
            entry = {
                id: "IP-" + String(data.address || "unknown").replace(/\./g, "-"),
                name: qsTr("INESA 电化学工作站"),
                model: "DJS-660E",
                status: "offline",
                ip: String(data.address || "-"),
                connection: "network",
                channels: 16,
                activeChannels: 0,
                firmware: "-",
                lastConnect: "-",
                isVirtual: false
            }
        }
        devices = devices.concat([entry])
        selectedDeviceId = entry.id
    }

    Component.onCompleted: {
        reloadDevicesFromDatabase()
        syncActiveDeviceFromDatabase()
        applyDefaultSelection()
    }

    Connections {
        target: typeof userBackend !== "undefined" ? userBackend : null
        function onIsLoggedInChanged() {
            if (!userBackend.isLoggedIn)
                return
            root.reloadDevicesFromDatabase()
            root.syncActiveDeviceFromDatabase()
            root.applyDefaultSelection()
        }
    }

    Connections {
        target: typeof EcDeviceManagementStore !== "undefined" ? EcDeviceManagementStore : null
        function onDatabaseReadyChanged() {
            if (EcDeviceManagementStore.databaseReady) {
                root.reloadDevicesFromDatabase()
                root.syncActiveDeviceFromDatabase()
                root.applyDefaultSelection()
            }
        }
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
            onActiveToggleRequested: function(deviceId) { root.requestActiveToggle(deviceId) }
            onAddDeviceRequested: addDeviceDialog.open()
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
                    onDeleteDeviceRequested: function(device) { root.requestDeleteDevice(device) }
                }
            }
        }
    }

    EcAddDeviceDialog {
        id: addDeviceDialog
        parent: Overlay.overlay
        onConfirmed: function(deviceData) {
            root.appendDeviceFromDialog(deviceData)
            root.featureAction("mgmt_config_add_device")
        }
    }

    EcDeleteDeviceConfirmDialog {
        id: deleteConfirmDialog
        parent: Overlay.overlay
        onConfirmed: root.performDeleteDevice()
        onCancelled: root.pendingDeleteDevice = null
        onClosed: {
            if (root.pendingDeleteDevice)
                root.pendingDeleteDevice = null
        }
    }
}
