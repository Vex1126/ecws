import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.GlobalSetting 1.0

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

    Connections {
        target: GlobalSettingStore
        function onSettingsChanged() { root.updateDirtyState() }
    }

    Connections {
        target: typeof databaseManager !== "undefined" ? databaseManager : null
        function onSessionChanged() { root.refreshActiveDevice() }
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

    Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: timeLabel.text = root.formatCurrentTime()
    }

    Flickable {
        id: flick
        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: contentColumn.implicitHeight
        boundsBehavior: Flickable.StopAtBounds

        ScrollBar.vertical: ScrollBar {
            policy: ScrollBar.AsNeeded
        }

        Column {
            id: contentColumn
            width: Math.min(flick.width - 48, 1400)
            x: Math.max(24, (flick.width - width) / 2)
            topPadding: 24
            bottomPadding: 24
            spacing: 24

            // ── 头部：flex justify-between items-center gap-3 / mb-6 ──
            RowLayout {
                width: parent.width
                spacing: 0

                // 左侧：返回 + 标题（gap-3）
                RowLayout {
                    spacing: 12

                    Rectangle {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.preferredWidth: 36
                        Layout.preferredHeight: 36
                        radius: 8
                        color: backMouse.containsMouse ? "#F0F0F0" : "#FAFAFA"

                        SVG {
                            anchors.centerIn: parent
                            width: 20
                            height: 20
                            iconName: "chevronLeft"
                            iconColor: "#1D2129"
                            strokeWidth: 1.5
                        }

                        MouseArea {
                            id: backMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.backRequested()
                        }
                    }

                    ColumnLayout {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 4

                        Label {
                            text: qsTr("全局设置")
                            font.pixelSize: 18
                            font.weight: Font.Medium
                            color: "#1D2129"
                        }

                        Label {
                            text: qsTr("配置和实验相关的系统参数")
                            font.pixelSize: 14
                            color: "#86909C"
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                // 右侧：操作按钮组（gap-3，贴右）
                RowLayout {
                    spacing: 12

                    Rectangle {
                        Layout.preferredWidth: resetRow.implicitWidth + 32
                        Layout.preferredHeight: 36
                        radius: 8
                        color: resetMouse.containsMouse ? "#F5F5F5" : "#FFFFFF"
                        border.width: 1
                        border.color: "#E8E8E8"

                        Row {
                            id: resetRow
                            anchors.centerIn: parent
                            spacing: 8

                            SVG {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 16
                                height: 16
                                iconName: "refresh"
                                iconColor: "#1D2129"
                                strokeWidth: 1.5
                            }

                            Label {
                                anchors.verticalCenter: parent.verticalCenter
                                text: qsTr("恢复默认")
                                font.pixelSize: 14
                                color: "#1D2129"
                            }
                        }

                        MouseArea {
                            id: resetMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: resetDialog.open()
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: saveRow.implicitWidth + 32
                        Layout.preferredHeight: 36
                        radius: 8
                        color: root.hasUnsavedChanges
                               ? (saveMouse.containsMouse ? "#1A5A93" : Theme.inesaPrimaryBlue)
                               : "#F5F5F5"
                        border.width: 0

                        Row {
                            id: saveRow
                            anchors.centerIn: parent
                            spacing: 8

                            SVG {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 16
                                height: 16
                                iconName: "save"
                                iconColor: root.hasUnsavedChanges ? "#FFFFFF" : "#86909C"
                                strokeWidth: 1.5
                            }

                            Label {
                                anchors.verticalCenter: parent.verticalCenter
                                text: qsTr("保存配置")
                                font.pixelSize: 14
                                color: root.hasUnsavedChanges ? "#FFFFFF" : "#86909C"
                            }
                        }

                        MouseArea {
                            id: saveMouse
                            anchors.fill: parent
                            hoverEnabled: root.hasUnsavedChanges
                            cursorShape: root.hasUnsavedChanges ? Qt.PointingHandCursor : Qt.ArrowCursor
                            enabled: root.hasUnsavedChanges
                            onClicked: root.handleSave()
                        }
                    }
                }
            }

            // ── 当前设备信息（有在线激活设备时显示）──
            Rectangle {
                width: parent.width
                visible: root.activeDeviceVisible
                height: visible ? deviceRow.implicitHeight + 32 : 0
                radius: 8
                color: "#FFFFFF"
                border.width: 1
                border.color: "#E8E8E8"

                RowLayout {
                    id: deviceRow
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 12

                    Rectangle {
                        Layout.preferredWidth: 36
                        Layout.preferredHeight: 36
                        radius: 8
                        color: root.activeDeviceOnline ? "#1A52C41A" : "#1A86909C"

                        SVG {
                            anchors.centerIn: parent
                            width: 20
                            height: 20
                            iconName: "zap"
                            iconColor: root.activeDeviceOnline ? "#52C41A" : "#86909C"
                            strokeWidth: 1.5
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Label {
                            text: root.activeDeviceTitle
                            font.pixelSize: 14
                            font.weight: Font.Medium
                            color: "#1D2129"
                        }

                        Label {
                            text: root.activeDeviceDetail
                            font.pixelSize: 12
                            color: "#86909C"
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: onlineBadge.implicitWidth + 24
                        Layout.preferredHeight: 30
                        radius: 8
                        color: root.activeDeviceOnline ? "#3352C41A" : "#3386909C"
                        border.width: 1
                        border.color: root.activeDeviceOnline ? "#4D52C41A" : "#4D86909C"

                        Label {
                            id: onlineBadge
                            anchors.centerIn: parent
                            text: root.activeDeviceOnline
                                  ? String(root.activeDevice.status_label || qsTr("在线"))
                                  : qsTr("离线")
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            color: root.activeDeviceOnline ? "#52C41A" : "#86909C"
                        }
                    }
                }
            }

            // ── 设置网格 ──
            Item {
                width: parent.width
                height: settingsGrid.implicitHeight

                GridLayout {
                    id: settingsGrid
                    width: parent.width
                    columns: width >= 1024 ? 2 : 1
                    columnSpacing: 24
                    rowSpacing: 24

                    // 工频设置
                    GsSectionCard {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.alignment: Qt.AlignTop
                        iconName: "zap"
                        title: qsTr("工频设置")
                        subtitle: "Line Frequency"

                        ColumnLayout {
                            width: parent.width
                            spacing: 12

                            GsInfoTip {
                                Layout.fillWidth: true
                                text: qsTr("工频设置影响交流阻抗测量和滤波算法，需与当地电网频率一致")
                            }

                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: 12
                                rowSpacing: 12

                                GsOptionTile {
                                    Layout.fillWidth: true
                                    title: "50 Hz"
                                    subtitle: qsTr("中国大陆、欧洲等")
                                    thickBorder: true
                                    titleSize: 20
                                    selected: root.lineFrequency === "50Hz"
                                    onClicked: {
                                        root.lineFrequency = "50Hz"
                                        root.markDirty()
                                    }
                                }

                                GsOptionTile {
                                    Layout.fillWidth: true
                                    title: "60 Hz"
                                    subtitle: qsTr("美国、日本等")
                                    thickBorder: true
                                    titleSize: 20
                                    selected: root.lineFrequency === "60Hz"
                                    onClicked: {
                                        root.lineFrequency = "60Hz"
                                        root.markDirty()
                                    }
                                }
                            }
                        }
                    }

                    // 坐标轴方向
                    GsSectionCard {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.alignment: Qt.AlignTop
                        iconName: "lineChart"
                        title: qsTr("坐标轴方向")
                        subtitle: "Axis Direction"

                        ColumnLayout {
                            width: parent.width
                            spacing: 12

                            GsInfoTip {
                                Layout.fillWidth: true
                                text: qsTr("决定图谱电位和电流增大方向")
                            }

                            Label {
                                text: qsTr("电位轴")
                                font.pixelSize: 14
                                color: "#1D2129"
                            }

                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: 12
                                rowSpacing: 12

                                GsOptionTile {
                                    Layout.fillWidth: true
                                    title: qsTr("向左正")
                                    selected: root.axisDirection.voltage === "positive-left"
                                    onClicked: {
                                        root.axisDirection = {
                                            voltage: "positive-left",
                                            current: root.axisDirection.current
                                        }
                                        root.markDirty()
                                    }
                                }

                                GsOptionTile {
                                    Layout.fillWidth: true
                                    title: qsTr("向右正")
                                    selected: root.axisDirection.voltage === "positive-right"
                                    onClicked: {
                                        root.axisDirection = {
                                            voltage: "positive-right",
                                            current: root.axisDirection.current
                                        }
                                        root.markDirty()
                                    }
                                }
                            }

                            Label {
                                text: qsTr("电流轴")
                                font.pixelSize: 14
                                color: "#1D2129"
                            }

                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: 12
                                rowSpacing: 12

                                GsOptionTile {
                                    Layout.fillWidth: true
                                    title: qsTr("向上正")
                                    selected: root.axisDirection.current === "positive-up"
                                    onClicked: {
                                        root.axisDirection = {
                                            voltage: root.axisDirection.voltage,
                                            current: "positive-up"
                                        }
                                        root.markDirty()
                                    }
                                }

                                GsOptionTile {
                                    Layout.fillWidth: true
                                    title: qsTr("向下正")
                                    selected: root.axisDirection.current === "positive-down"
                                    onClicked: {
                                        root.axisDirection = {
                                            voltage: root.axisDirection.voltage,
                                            current: "positive-down"
                                        }
                                        root.markDirty()
                                    }
                                }
                            }
                        }
                    }

                    // 电流极性
                    GsSectionCard {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.alignment: Qt.AlignTop
                        iconName: "activity"
                        title: qsTr("电流极性")
                        subtitle: "Current Polarity"

                        ColumnLayout {
                            width: parent.width
                            spacing: 12

                            GsInfoTip {
                                Layout.fillWidth: true
                                text: qsTr("定义阳极电流和阴极电流的正负符号约定")
                            }

                            GsOptionTile {
                                Layout.fillWidth: true
                                title: qsTr("阳极电流为正 (IUPAC 标准)")
                                subtitle: qsTr("氧化反应电流为正值，还原反应电流为负值")
                                thickBorder: true
                                titleSize: 15
                                selected: root.currentPolarity === "anodic-positive"
                                onClicked: {
                                    root.currentPolarity = "anodic-positive"
                                    root.markDirty()
                                }
                            }

                            GsOptionTile {
                                Layout.fillWidth: true
                                title: qsTr("阴极电流为正 (传统约定)")
                                subtitle: qsTr("还原反应电流为正值，氧化反应电流为负值")
                                thickBorder: true
                                titleSize: 15
                                selected: root.currentPolarity === "cathodic-positive"
                                onClicked: {
                                    root.currentPolarity = "cathodic-positive"
                                    root.markDirty()
                                }
                            }
                        }
                    }

                    // 数据长度
                    GsSectionCard {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.alignment: Qt.AlignTop
                        iconName: "database"
                        title: qsTr("数据长度")
                        subtitle: "Data Length"

                        ColumnLayout {
                            width: parent.width
                            spacing: 12

                            GsInfoTip {
                                Layout.fillWidth: true
                                text: qsTr("决定每组数据的最大长度，每当数据超过允许的最大点数时，数据存储间隔会自动加倍。")
                            }

                            Label {
                                text: qsTr("数据长度")
                                font.pixelSize: 14
                                color: "#1D2129"
                            }

                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: 12
                                rowSpacing: 12

                                Repeater {
                                    model: root.dataLengthOptions

                                    GsOptionTile {
                                        Layout.fillWidth: true
                                        title: modelData + "K"
                                        selected: root.dataLength === modelData
                                        onClicked: {
                                            root.dataLength = modelData
                                            root.markDirty()
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // 时间同步（跨两列）
                    GsSectionCard {
                        Layout.fillWidth: true
                        Layout.columnSpan: settingsGrid.columns
                        iconName: "clock"
                        title: qsTr("时间同步")
                        subtitle: "Time Synchronization"

                        ColumnLayout {
                            width: parent.width
                            spacing: 16

                            GsInfoTip {
                                Layout.fillWidth: true
                                text: qsTr("决定设备与电脑时间同步的方式")
                            }

                            RowLayout {
                                spacing: 12

                                CheckBox {
                                    id: timeSyncCheck
                                    checked: root.timeSync.enabled
                                    onToggled: {
                                        root.timeSync = { enabled: checked }
                                        root.markDirty()
                                    }

                                    indicator: Rectangle {
                                        implicitWidth: 16
                                        implicitHeight: 16
                                        radius: 4
                                        border.width: 1
                                        border.color: "#E8E8E8"
                                        color: timeSyncCheck.checked ? Theme.inesaPrimaryBlue : "#FFFFFF"

                                        SVG {
                                            anchors.centerIn: parent
                                            visible: timeSyncCheck.checked
                                            width: 12
                                            height: 12
                                            iconName: "check"
                                            iconColor: "#FFFFFF"
                                            strokeWidth: 2
                                        }
                                    }
                                }

                                Label {
                                    text: qsTr("设备连接时，自动启动时间同步")
                                    font.pixelSize: 14
                                    font.weight: Font.Medium
                                    color: "#1D2129"
                                }
                            }

                            ColumnLayout {
                                Layout.maximumWidth: 448
                                spacing: 12

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: timeBoxColumn.implicitHeight + 32
                                    radius: 8
                                    color: "#33F5F5F5"
                                    border.width: 1
                                    border.color: "#E8E8E8"

                                    ColumnLayout {
                                        id: timeBoxColumn
                                        anchors.fill: parent
                                        anchors.margins: 16
                                        spacing: 8

                                        Label {
                                            text: qsTr("当前系统时间")
                                            font.pixelSize: 12
                                            color: "#86909C"
                                        }

                                        Label {
                                            id: timeLabel
                                            text: root.formatCurrentTime()
                                            font.pixelSize: 16
                                            font.weight: Font.Medium
                                            font.family: "Consolas, Courier New, monospace"
                                            color: "#1D2129"
                                        }
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 36
                                    radius: 8
                                    color: syncMouse.containsMouse ? "#1A5A93" : Theme.inesaPrimaryBlue

                                    Row {
                                        anchors.centerIn: parent
                                        spacing: 8

                                        SVG {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 16
                                            height: 16
                                            iconName: "clock"
                                            iconColor: "#FFFFFF"
                                            strokeWidth: 1.5
                                        }

                                        Label {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: qsTr("手动同步到设备")
                                            font.pixelSize: 14
                                            color: "#FFFFFF"
                                        }
                                    }

                                    MouseArea {
                                        id: syncMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.handleTimeSyncNow()
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ── 未保存提示 ──
    Rectangle {
        visible: root.hasUnsavedChanges
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 32
        width: unsavedRow.implicitWidth + 48
        height: 44
        radius: 8
        color: "#FF7D00"
        z: 10

        SequentialAnimation on opacity {
            running: root.hasUnsavedChanges
            loops: Animation.Infinite
            NumberAnimation { from: 1.0; to: 0.7; duration: 800 }
            NumberAnimation { from: 0.7; to: 1.0; duration: 800 }
        }

        Row {
            id: unsavedRow
            anchors.centerIn: parent
            spacing: 12

            SVG {
                anchors.verticalCenter: parent.verticalCenter
                width: 20
                height: 20
                iconName: "alert"
                iconColor: "#FFFFFF"
                strokeWidth: 1.5
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("您有未保存的更改")
                font.pixelSize: 14
                font.weight: Font.Medium
                color: "#FFFFFF"
            }
        }
    }

    GsResetConfirmDialog {
        id: resetDialog
        parent: Overlay.overlay
        onConfirmed: root.applyDefaults()
    }
}
