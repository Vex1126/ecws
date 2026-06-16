import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.PrimaryUI 1.0

Item {
    id: root

    property var devices: []
    property string selectedDeviceId: ""
    property string activeDeviceId: ""
    property bool locked: false

    readonly property bool hasSelectedDevice: {
        var id = String(selectedDeviceId || "").trim()
        if (id.length === 0)
            return false
        for (var i = 0; i < devices.length; ++i) {
            if (String(devices[i].id) === id)
                return true
        }
        return false
    }

    readonly property var selectedDevice: {
        var id = String(selectedDeviceId || "").trim()
        if (id.length === 0)
            return ({})
        for (var i = 0; i < devices.length; ++i) {
            if (String(devices[i].id) === id)
                return devices[i]
        }
        return ({})
    }

    readonly property bool selectedActivated: {
        if (!hasSelectedDevice)
            return false
        var id = String(selectedDeviceId || "").trim()
        var active = String(activeDeviceId || "").trim()
        return id.length > 0 && active.length > 0 && id === active
    }
    readonly property bool selectedOffline: !hasSelectedDevice || String(selectedDevice.status || "") !== "online"
    readonly property bool selectedOnlineAndActivated: selectedActivated && !selectedOffline
    readonly property bool canDeleteDevice: hasSelectedDevice && !selectedOnlineAndActivated
    readonly property string activationStatusText: !hasSelectedDevice ? "-" : (selectedActivated ? qsTr("已激活") : qsTr("未激活"))
    readonly property color activationStatusColor: !hasSelectedDevice ? _mutedFg : (selectedActivated ? Theme.inesaPrimaryBlue : _mutedFg)

    signal deleteDeviceRequested(var device)

    property string editingIp: ""
    property var experimentStats: ({})

    readonly property color _mutedFg: "#64748B"
    readonly property color _rowBorder: "#E2E8F0"
    readonly property color _successFg: "#22C55E"
    readonly property color _accentFg: "#06B6D4"

    onSelectedDeviceIdChanged: {
        editingIp = ""
        loadExperimentStatistics()
    }

    function formatThousands(value) {
        var num = Math.round(Number(value))
        if (isNaN(num))
            return "-"
        var s = String(num)
        return s.replace(/\B(?=(\d{3})+(?!\d))/g, ",")
    }

    function formatExperimentCount(value) {
        return formatThousands(value) + " " + qsTr("次")
    }

    function formatSuccessRate(value) {
        var num = Number(value)
        if (isNaN(num))
            return "-"
        return num.toFixed(1) + "%"
    }

    function formatRuntimeHours(value) {
        return formatThousands(value) + " " + qsTr("小时")
    }

    function loadExperimentStatistics() {
        var serial = String(selectedDeviceId || "").trim()
        if (serial.length === 0) {
            experimentStats = {}
            return
        }

        var stats = null
        if (typeof databaseManager !== "undefined" && databaseManager
                && typeof databaseManager.queryEcDeviceExperimentStatistics === "function") {
            stats = databaseManager.queryEcDeviceExperimentStatistics(serial)
        } else if (typeof EcDeviceManagementStore !== "undefined"
                && typeof EcDeviceManagementStore.queryExperimentStatistics === "function") {
            stats = EcDeviceManagementStore.queryExperimentStatistics(serial)
        }

        experimentStats = stats && stats.visible ? stats : {}
    }

    Component.onCompleted: loadExperimentStatistics()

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
                    text: root.hasSelectedDevice
                          ? (String(root.selectedDevice.name || "-") + " - " + String(root.selectedDevice.id || "-"))
                          : "-"
                    font.pixelSize: 14
                    color: root._mutedFg
                }
            }

            Rectangle {
                visible: root.selectedOnlineAndActivated
                radius: 8
                border.width: 1
                border.color: "#93C5FD"
                color: "#EFF6FF"
                implicitWidth: activeBadgeRow.implicitWidth + 24
                implicitHeight: 34

                Row {
                    id: activeBadgeRow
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
                        font.pixelSize: 14
                        font.weight: Font.Medium
                        color: Theme.inesaPrimaryBlue
                    }
                    SVG {
                        visible: root.locked
                        width: 16
                        height: 16
                        iconName: "lock"
                        iconColor: "#D97706"
                        strokeWidth: 1.5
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
                    { icon: String(root.selectedDevice.status) === "online" ? "power" : "link", text: String(root.selectedDevice.status) === "online" ? qsTr("断开设备") : qsTr("连接设备"), fill: String(root.selectedDevice.status) === "online" ? "#F59E0B" : Theme.inesaPrimaryBlue, fg: "#FFFFFF" },
                    { icon: "settings", text: qsTr("设备配置"), fill: "#FFFFFF", fg: Theme.textPrimary, border: Theme.borderColor },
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
                            font.pixelSize: 14
                            color: modelData.fg
                        }
                    }
                }
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                id: deleteBtn
                radius: 8
                border.width: 1
                border.color: "#FCA5A5"
                color: deleteMouse.containsMouse && root.canDeleteDevice ? "#FEE2E2" : "#FFF1F2"
                opacity: root.canDeleteDevice ? 1.0 : 0.45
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
                        font.pixelSize: 14
                        color: "#DC2626"
                    }
                }

                MouseArea {
                    id: deleteMouse
                    anchors.fill: parent
                    hoverEnabled: root.canDeleteDevice
                    enabled: root.canDeleteDevice
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: root.deleteDeviceRequested(root.selectedDevice)
                }
            }
        }

        GridLayout {
            width: parent.width
            columns: 2
            columnSpacing: 24
            rowSpacing: 24

            EcDeviceSectionCard {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                title: qsTr("基本信息")
                iconName: "settings"
                iconColor: Theme.inesaPrimaryBlue
                showReadonlyBadge: root.selectedOnlineAndActivated

                Column {
                    width: parent.width
                    spacing: 12

                    EcDeviceInfoRow {
                        width: parent.width
                        label: qsTr("设备名称")
                        value: String(root.selectedDevice.name || "-")
                    }
                    EcDeviceInfoRow {
                        width: parent.width
                        label: qsTr("设备型号")
                        value: String(root.selectedDevice.model || "-")
                    }
                    EcDeviceInfoRow {
                        width: parent.width
                        label: qsTr("设备序列号")
                        value: String(root.selectedDevice.id || "-")
                    }
                    EcDeviceInfoRow {
                        width: parent.width
                        label: qsTr("设备类型")
                        value: !root.hasSelectedDevice ? "-"
                               : (root.selectedDevice.isVirtual ? qsTr("虚拟设备") : qsTr("真实设备"))
                    }
                    EcDeviceInfoRow {
                        width: parent.width
                        label: qsTr("激活状态")
                        value: root.activationStatusText
                        valueColor: root.activationStatusColor
                    }
                    EcDeviceInfoRow {
                        width: parent.width
                        label: qsTr("连接方式")
                        value: !root.hasSelectedDevice ? "-"
                               : (String(root.selectedDevice.connection) === "network" ? qsTr("网络连接") : qsTr("USB连接"))
                    }

                    // IP 地址：离线可编辑（对齐设计稿 input）
                    Item {
                        width: parent.width
                        implicitHeight: ipRowLayout.height + 1

                        RowLayout {
                            id: ipRowLayout
                            width: parent.width
                            height: 30
                            spacing: 8

                            Label {
                                text: qsTr("IP地址")
                                font.pixelSize: 14
                                color: root._mutedFg
                            }
                            Item { Layout.fillWidth: true }
                            TextField {
                                id: ipField
                                visible: root.hasSelectedDevice && root.selectedOffline
                                Layout.preferredWidth: 160
                                Layout.preferredHeight: 30
                                text: root.editingIp.length > 0 ? root.editingIp : String(root.selectedDevice.ip || "")
                                placeholderText: "192.168.1.100"
                                font.pixelSize: 14
                                font.weight: Font.Medium
                                horizontalAlignment: Text.AlignRight
                                color: Theme.textPrimary
                                padding: 4
                                background: Rectangle {
                                    radius: 4
                                    border.width: 1
                                    border.color: ipField.activeFocus ? Theme.inesaPrimaryBlue : root._rowBorder
                                    color: Theme.backgroundColor
                                }
                                onTextEdited: root.editingIp = text
                            }
                            Label {
                                visible: !root.hasSelectedDevice || !root.selectedOffline
                                text: !root.hasSelectedDevice ? "-" : String(root.selectedDevice.ip || "-")
                                font.pixelSize: 14
                                font.weight: Font.Medium
                                color: Theme.textPrimary
                                horizontalAlignment: Text.AlignRight
                            }
                        }

                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: parent.width
                            height: 1
                            color: root._rowBorder
                        }
                    }

                    EcDeviceInfoRow {
                        width: parent.width
                        label: qsTr("固件版本")
                        value: String(root.selectedDevice.firmware || "-")
                    }
                    EcDeviceInfoRow {
                        width: parent.width
                        label: qsTr("最后连接")
                        value: String(root.selectedDevice.lastConnect || "-")
                        showBottomBorder: false
                    }

                    Column {
                        width: parent.width
                        spacing: 8
                        visible: root.selectedOffline && root.editingIp.length > 0
                                 && root.editingIp !== String(root.selectedDevice.ip || "")

                        Item { width: 1; height: 16 }

                        Rectangle {
                            width: parent.width
                            height: 1
                            color: root._rowBorder
                        }

                        RowLayout {
                            width: parent.width
                            spacing: 8

                            Rectangle {
                                Layout.fillWidth: true
                                height: 36
                                radius: 8
                                color: Theme.inesaPrimaryBlue
                                Label {
                                    anchors.centerIn: parent
                                    text: qsTr("保存修改")
                                    font.pixelSize: 14
                                    color: "#FFFFFF"
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.editingIp = ""
                                }
                            }
                            Rectangle {
                                Layout.fillWidth: true
                                height: 36
                                radius: 8
                                border.width: 1
                                border.color: root._rowBorder
                                color: "#FFFFFF"
                                Label {
                                    anchors.centerIn: parent
                                    text: qsTr("取消")
                                    font.pixelSize: 14
                                    color: Theme.textPrimary
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.editingIp = ""
                                }
                            }
                        }
                    }
                }
            }

            EcDeviceSectionCard {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                title: qsTr("通道状态")
                iconName: "zap"
                iconColor: "#06B6D4"

                GridLayout {
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8
                    width: parent.width

                    Repeater {
                        model: root.hasSelectedDevice ? Number(root.selectedDevice.channels || 0) : 0
                        delegate: Rectangle {
                            required property int index
                            readonly property bool running: index < Number(root.selectedDevice.activeChannels || 0)
                            width: (parent.width - 8) / 2
                            implicitHeight: channelCol.implicitHeight + 24
                            radius: 6
                            border.width: 1
                            border.color: "#E2E8F0"
                            color: running ? "#ECFEFF" : "#F8FAFC"

                            Column {
                                id: channelCol
                                width: parent.width - 24
                                anchors.centerIn: parent
                                spacing: 8

                                RowLayout {
                                    width: parent.width
                                    spacing: 8

                                    Label {
                                        text: "CH-" + String(index + 1).padStart(2, "0")
                                        font.pixelSize: 14
                                        font.weight: Font.Medium
                                        color: Theme.textPrimary
                                    }

                                    Item { Layout.fillWidth: true }

                                    Rectangle {
                                        Layout.preferredWidth: 8
                                        Layout.preferredHeight: 8
                                        radius: 4
                                        color: running ? root._accentFg : root._mutedFg
                                    }
                                }

                                Label {
                                    width: parent.width
                                    text: running ? qsTr("运行中") : qsTr("空闲")
                                    font.pixelSize: 12
                                    color: root._mutedFg
                                }

                                Column {
                                    width: parent.width
                                    visible: running
                                    spacing: 4
                                    topPadding: 8

                                    Rectangle {
                                        width: parent.width
                                        height: 1
                                        color: root._rowBorder
                                    }

                                    RowLayout {
                                        width: parent.width
                                        Label {
                                            text: "I:"
                                            font.pixelSize: 12
                                            color: root._mutedFg
                                        }
                                        Item { Layout.fillWidth: true }
                                        Label {
                                            text: "2.34 mA"
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                            color: Theme.textPrimary
                                        }
                                    }

                                    RowLayout {
                                        width: parent.width
                                        Label {
                                            text: "E:"
                                            font.pixelSize: 12
                                            color: root._mutedFg
                                        }
                                        Item { Layout.fillWidth: true }
                                        Label {
                                            text: "0.45 V"
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                            color: Theme.textPrimary
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            EcDeviceSectionCard {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                title: qsTr("设备状态")
                iconName: "activity"
                iconColor: root._successFg

                Column {
                    width: parent.width
                    spacing: 12

                    EcDeviceInfoRow {
                        width: parent.width
                        label: qsTr("运行状态")
                        value: !root.hasSelectedDevice ? "-"
                               : (String(root.selectedDevice.status) === "online" ? qsTr("正常运行") : qsTr("离线"))
                        valueColor: !root.hasSelectedDevice ? Theme.textPrimary
                                    : (String(root.selectedDevice.status) === "online" ? root._successFg : root._mutedFg)
                    }
                    EcDeviceInfoRow {
                        width: parent.width
                        label: qsTr("总通道数")
                        value: !root.hasSelectedDevice ? "-" : String(root.selectedDevice.channels || 0)
                    }
                    EcDeviceInfoRow {
                        width: parent.width
                        label: qsTr("活动通道")
                        value: !root.hasSelectedDevice ? "-" : String(root.selectedDevice.activeChannels || 0)
                        valueColor: !root.hasSelectedDevice ? Theme.textPrimary : root._accentFg
                    }
                    EcDeviceInfoRow {
                        width: parent.width
                        label: qsTr("空闲通道")
                        value: !root.hasSelectedDevice ? "-"
                               : String(Math.max(0, Number(root.selectedDevice.channels || 0) - Number(root.selectedDevice.activeChannels || 0)))
                    }
                    EcDeviceInfoRow {
                        width: parent.width
                        label: qsTr("设备温度")
                        value: !root.hasSelectedDevice ? "-" : "42.5 °C"
                    }
                    EcDeviceInfoRow {
                        width: parent.width
                        label: qsTr("运行时间")
                        value: !root.hasSelectedDevice ? "-" : qsTr("3小时28分钟")
                        showBottomBorder: false
                    }
                }
            }

            EcDeviceSectionCard {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                title: qsTr("实验统计")
                iconName: "activity"
                iconColor: Theme.inesaPrimaryBlue

                Column {
                    width: parent.width
                    spacing: 12

                    EcDeviceInfoRow {
                        width: parent.width
                        label: qsTr("今日实验")
                        value: root.experimentStats.today_experiments !== undefined
                               ? root.formatExperimentCount(root.experimentStats.today_experiments)
                               : "-"
                    }
                    EcDeviceInfoRow {
                        width: parent.width
                        label: qsTr("本周实验")
                        value: root.experimentStats.week_experiments !== undefined
                               ? root.formatExperimentCount(root.experimentStats.week_experiments)
                               : "-"
                    }
                    EcDeviceInfoRow {
                        width: parent.width
                        label: qsTr("本月实验")
                        value: root.experimentStats.month_experiments !== undefined
                               ? root.formatExperimentCount(root.experimentStats.month_experiments)
                               : "-"
                    }
                    EcDeviceInfoRow {
                        width: parent.width
                        label: qsTr("总实验数")
                        value: root.experimentStats.total_experiments !== undefined
                               ? root.formatExperimentCount(root.experimentStats.total_experiments)
                               : "-"
                    }
                    EcDeviceInfoRow {
                        width: parent.width
                        label: qsTr("成功率")
                        value: root.experimentStats.success_rate !== undefined
                               ? root.formatSuccessRate(root.experimentStats.success_rate)
                               : "-"
                        valueColor: root.experimentStats.success_rate !== undefined ? root._successFg : Theme.textPrimary
                    }
                    EcDeviceInfoRow {
                        width: parent.width
                        label: qsTr("累计运行时长")
                        value: root.experimentStats.total_runtime_hours !== undefined
                               ? root.formatRuntimeHours(root.experimentStats.total_runtime_hours)
                               : "-"
                        showBottomBorder: false
                    }
                }
            }
        }
    }
}
