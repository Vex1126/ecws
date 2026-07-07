import QtQuick
import QtQuick.Controls
import ec.GlobalSetting 1.0

/**
 * 全局设置页 — 对齐 doc/雷磁电化学工作站-20260609 GlobalSettings.tsx
 */
Item {
    id: root

    signal backRequested()

    property string lineFrequency: "50Hz"
    property var axisDirection: ({ voltage: "positive-left", current: "positive-up" })
    property string currentPolarity: "anodic-positive"
    property int dataLength: 256
    property var timeSync: ({ enabled: true })
    property bool hasUnsavedChanges: false
    property var activeDevice: ({ visible: false })

    readonly property var dataLengthOptions: [256, 4096, 512, 8192, 1024, 16384, 2048]
    readonly property bool activeDeviceVisible: activeDevice && activeDevice.visible === true
    readonly property string activeDeviceTitle: activeDeviceVisible
        ? (qsTr("当前激活设备：") + String(activeDevice.device_name || ""))
        : ""
    readonly property string activeDeviceDetail: {
        if (!activeDeviceVisible)
            return ""
        var serial = String(activeDevice.serial_number || "-")
        var ip = String(activeDevice.ip_address || "-")
        return serial + " • " + ip + " • " + formatFirmware(activeDevice.firmware_version)
    }
    readonly property bool activeDeviceOnline: activeDeviceVisible
        && String(activeDevice.status || "") === "online"

    function loadFromStore() {
        var snap = GlobalSettingStore.snapshot()
        lineFrequency = snap.lineFrequency
        axisDirection = snap.axisDirection
        currentPolarity = snap.currentPolarity
        dataLength = snap.dataLength
        timeSync = snap.timeSync
        updateDirtyState()
    }

    function updateDirtyState() {
        hasUnsavedChanges = !GlobalSettingStore.matchesDraft(
            lineFrequency,
            axisDirection,
            currentPolarity,
            dataLength,
            timeSync
        )
    }

    function markDirty() {
        updateDirtyState()
    }

    function applyDefaults() {
        GlobalSettingStore.resetToDefaults()
        loadFromStore()
    }

    function handleSave() {
        if (!GlobalSettingStore.save(
                lineFrequency,
                axisDirection,
                currentPolarity,
                dataLength,
                timeSync)) {
            console.warn("[GlobalSetting] save rejected: invalid settings")
            return
        }
        updateDirtyState()
    }

    function handleTimeSyncNow() {
        var now = GlobalSettingStore.syncTimeToDeviceNow()
        console.log("[GlobalSetting] sync time to device:", now)
    }

    function openResetDialog() {
        resetDialog.open()
    }

    function formatCurrentTime() {
        return Qt.formatDateTime(new Date(), "yyyy-MM-dd hh:mm:ss")
    }

    function formatFirmware(version) {
        var ver = String(version || "").trim()
        if (!ver.length || ver === "-")
            return qsTr("固件版本") + " -"
        if (ver.toLowerCase().startsWith("v"))
            return qsTr("固件版本") + " " + ver
        return qsTr("固件版本") + " v" + ver
    }

    function refreshActiveDevice() {
        if (typeof databaseManager === "undefined" || !databaseManager
                || typeof databaseManager.queryEcActiveDevice !== "function") {
            activeDevice = { visible: false }
            return
        }
        activeDevice = databaseManager.queryEcActiveDevice()
    }

    Connections {
        target: GlobalSettingStore
        function onSettingsChanged() { root.updateDirtyState() }
    }

    Connections {
        target: typeof userBackend !== "undefined" ? userBackend : null
        function onIsLoggedInChanged() {
            if (userBackend.isLoggedIn)
                root.refreshActiveDevice()
        }
    }

    Timer {
        interval: 15000
        repeat: true
        running: true
        onTriggered: root.refreshActiveDevice()
    }

    Component.onCompleted: {
        loadFromStore()
        refreshActiveDevice()
    }

    Flickable {
        id: flick
        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: contentColumn.implicitHeight
        boundsBehavior: Flickable.StopAtBounds

        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        Column {
            id: contentColumn
            width: Math.min(flick.width - 48, 1400)
            x: Math.max(24, (flick.width - width) / 2)
            topPadding: 24
            bottomPadding: 24
            spacing: 24

            GsPageHeader {
                width: parent.width
                host: root
            }

            GsActiveDeviceCard {
                width: parent.width
                host: root
            }

            GsSettingsGrid {
                width: parent.width
                host: root
            }
        }
    }

    GsUnsavedBanner {
        host: root
    }

    GsResetConfirmDialog {
        id: resetDialog
        parent: Overlay.overlay
        onConfirmed: root.applyDefaults()
    }
}
