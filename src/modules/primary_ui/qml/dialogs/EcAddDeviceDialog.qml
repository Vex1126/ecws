import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

Popup {
    id: root

    signal confirmed(var deviceData)
    signal cancelled()

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 0

    readonly property int dialogWidth: 800
    readonly property int dialogMaxHeight: 600
    readonly property color borderColor: Theme.borderColor || "#E2E8F0"
    readonly property color mutedHeaderBg: "#F8FAFC"
    readonly property color selectedRowBg: Qt.rgba(37 / 255, 99 / 255, 235 / 255, 0.2)
    readonly property color hoverRowBg: Qt.rgba(241 / 255, 245 / 255, 249 / 255, 0.3)
    readonly property color virtualPanelBg: Qt.rgba(241 / 255, 245 / 255, 249 / 255, 0.2)

    property string mode: "online"
    property int selectedOnlineIndex: 0
    property string customIp: "192.168.0.1"
    property bool autoConnect: false
    property string virtualDeviceName: qsTr("虚拟设备")
    property string virtualDeviceModel: "DJS-660E"
    property int virtualDeviceChannels: 16
    property int hoveredOnlineRow: -1

    readonly property var onlineDevices: [
        { comm: "COM3", device: "DJS-660E", address: "192.168.1.105", serialNumber: "SN20260430001" },
        { comm: "COM5", device: "DJS-630", address: "192.168.1.106", serialNumber: "SN20260428002" }
    ]

    readonly property var virtualModels: ["DJS-660E", "DJS-660", "DJS-630"]
    readonly property var virtualChannelOptions: [1, 4, 8, 16]

    width: Math.min(dialogWidth, (parent ? parent.width : dialogWidth) - 40)
    height: Math.min(dialogMaxHeight, headerBar.height + contentScroll.contentHeight + footerBar.height)
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - height) / 2) : 0

    Overlay.modal: Rectangle {
        color: "#80000000"
    }

    background: Rectangle {
        radius: 8
        color: Theme.backgroundColor || "#FFFFFF"
        border.width: 1
        border.color: root.borderColor
    }

    function resetForm() {
        mode = "online"
        selectedOnlineIndex = 0
        customIp = "192.168.0.1"
        autoConnect = false
        virtualDeviceName = qsTr("虚拟设备")
        virtualDeviceModel = "DJS-660E"
        virtualDeviceChannels = 16
        hoveredOnlineRow = -1
    }

    function triggerCancel() {
        root.cancelled()
        root.close()
    }

    function triggerConfirm() {
        if (mode === "online" && selectedOnlineIndex >= 0 && selectedOnlineIndex < onlineDevices.length) {
            var online = onlineDevices[selectedOnlineIndex]
            root.confirmed({
                comm: online.comm,
                device: online.device,
                address: online.address,
                serialNumber: online.serialNumber,
                autoConnect: autoConnect,
                isVirtual: false
            })
        } else if (mode === "custom") {
            root.confirmed({
                address: customIp,
                autoConnect: autoConnect,
                isVirtual: false
            })
        } else if (mode === "virtual") {
            root.confirmed({
                name: virtualDeviceName,
                model: virtualDeviceModel,
                channels: virtualDeviceChannels,
                autoConnect: autoConnect,
                isVirtual: true
            })
        }
        root.close()
    }

    onClosed: resetForm()

    Keys.onEscapePressed: function(event) {
        event.accepted = true
        triggerCancel()
    }

    component DialogRadio: RowLayout {
        id: radioRoot
        property string groupValue: ""
        property string value: ""
        property alias labelText: radioLabel.text
        signal triggered()

        spacing: 8
        Layout.preferredHeight: 16

        Rectangle {
            width: 16
            height: 16
            radius: 8
            color: "#FFFFFF"
            border.width: radioRoot.groupValue === radioRoot.value ? 5 : 1
            border.color: radioRoot.groupValue === radioRoot.value ? Theme.inesaPrimaryBlue : "#CBD5E1"
        }

        Label {
            id: radioLabel
            font.pixelSize: 14
            font.weight: Font.Medium
            color: Theme.textPrimary
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: radioRoot.triggered()
        }
    }

    component OnlineTableCell: Label {
        property bool valueMono: false
        property bool headerStyle: false

        Layout.fillWidth: true
        Layout.preferredHeight: 44
        leftPadding: 16
        verticalAlignment: Text.AlignVCenter
        font.pixelSize: 13
        font.weight: headerStyle ? Font.Medium : Font.Normal
        font.family: valueMono ? "Consolas" : undefined
        color: Theme.textPrimary
        elide: Text.ElideRight
    }

    component OutlineButton: Rectangle {
        id: outlineBtn
        property string label: ""
        property string iconName: ""
        implicitHeight: 36
        implicitWidth: Math.max(72, btnRow.implicitWidth + 32)
        radius: 8
        border.width: 1
        border.color: root.borderColor
        color: outlineMouse.pressed ? "#EEF2F7" : (outlineMouse.containsMouse ? "#F8FAFC" : "#FFFFFF")

        Row {
            id: btnRow
            anchors.centerIn: parent
            spacing: 8

            SVG {
                visible: outlineBtn.iconName.length > 0
                width: 16
                height: 16
                iconName: outlineBtn.iconName
                iconColor: Theme.textPrimary
                strokeWidth: 1.5
            }

            Label {
                text: outlineBtn.label
                font.pixelSize: 14
                color: Theme.textPrimary
            }
        }

        MouseArea {
            id: outlineMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: outlineBtn.clicked()
        }

        signal clicked()
    }

    component StyledField: TextField {
        font.pixelSize: 14
        color: Theme.textPrimary
        padding: 8
        selectByMouse: true
        background: Rectangle {
            radius: 8
            border.width: 1
            border.color: parent.activeFocus ? Theme.inesaPrimaryBlue : root.borderColor
            color: Theme.backgroundColor || "#FFFFFF"
        }
    }

    component StyledCombo: ComboBox {
        font.pixelSize: 14
        implicitHeight: 36
        background: Rectangle {
            radius: 8
            border.width: 1
            border.color: parent.activeFocus ? Theme.inesaPrimaryBlue : root.borderColor
            color: Theme.backgroundColor || "#FFFFFF"
        }
        contentItem: Label {
            leftPadding: 12
            text: parent.displayText
            font.pixelSize: 14
            color: Theme.textPrimary
            verticalAlignment: Text.AlignVCenter
        }
    }

    contentItem: Column {
        width: root.width

        Rectangle {
            id: headerBar
            width: parent.width
            height: 54
            color: "transparent"
            border.width: 0

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: root.borderColor
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 24
                anchors.rightMargin: 24

                Label {
                    Layout.fillWidth: true
                    text: qsTr("添加设备")
                    font.pixelSize: 18
                    font.weight: Font.Medium
                    color: Theme.textPrimary
                }

                Rectangle {
                    width: 28
                    height: 28
                    radius: 4
                    color: closeMouse.containsMouse ? "#F1F5F9" : "transparent"

                    SVG {
                        anchors.centerIn: parent
                        width: 20
                        height: 20
                        iconName: "x"
                        iconColor: Theme.textSecondary
                        strokeWidth: 1.5
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.triggerCancel()
                    }
                }
            }
        }

        Flickable {
            id: contentScroll
            width: parent.width
            height: Math.min(492, contentCol.implicitHeight + 48)
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: contentCol.implicitHeight + 48
            ScrollBar.vertical: ScrollBar {
                policy: contentCol.implicitHeight > height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
            }

            Column {
                id: contentCol
                width: parent.width - 48
                x: 24
                y: 24
                spacing: 24

                // 在线设备
                Column {
                    width: parent.width
                    spacing: 12

                    DialogRadio {
                        groupValue: root.mode
                        value: "online"
                        labelText: qsTr("在线设备")
                        onTriggered: root.mode = "online"
                    }

                    Rectangle {
                        id: onlineTableFrame
                        width: parent.width
                        implicitHeight: onlineGrid.implicitHeight
                        radius: 8
                        border.width: 1
                        border.color: root.borderColor
                        color: "#FFFFFF"
                        clip: true

                        GridLayout {
                            id: onlineGrid
                            width: parent.width
                            columns: 4
                            columnSpacing: 0
                            rowSpacing: 0

                            Repeater {
                                model: [
                                    qsTr("序号"),
                                    qsTr("设备型号"),
                                    qsTr("IP地址"),
                                    qsTr("序列号")
                                ]
                                delegate: Item {
                                    required property int index
                                    required property var modelData

                                    Layout.row: 0
                                    Layout.column: index
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 44

                                    Rectangle {
                                        anchors.fill: parent
                                        color: root.mutedHeaderBg
                                    }

                                    OnlineTableCell {
                                        anchors.fill: parent
                                        text: modelData
                                        headerStyle: true
                                    }
                                }
                            }

                            Repeater {
                                model: root.onlineDevices.length
                                delegate: Item {
                                    required property int index

                                    readonly property bool selected: root.mode === "online"
                                                                               && root.selectedOnlineIndex === index
                                    readonly property bool hovered: root.hoveredOnlineRow === index

                                    Layout.row: index + 1
                                    Layout.column: 0
                                    Layout.columnSpan: 4
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 44

                                    Rectangle {
                                        anchors.fill: parent
                                        color: {
                                            if (selected)
                                                return root.selectedRowBg
                                            if (hovered)
                                                return root.hoverRowBg
                                            return "#FFFFFF"
                                        }
                                    }
                                }
                            }

                            Repeater {
                                model: root.onlineDevices.length * 4
                                delegate: Item {
                                    required property int index

                                    readonly property int dataRow: Math.floor(index / 4)
                                    readonly property int col: index % 4
                                    readonly property var device: root.onlineDevices[dataRow]

                                    Layout.row: dataRow + 1
                                    Layout.column: col
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 44

                                    OnlineTableCell {
                                        anchors.fill: parent
                                        valueMono: col >= 2
                                        text: {
                                            switch (col) {
                                            case 0: return String(dataRow + 1)
                                            case 1: return device.device
                                            case 2: return device.address
                                            case 3: return device.serialNumber
                                            default: return ""
                                            }
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onEntered: root.hoveredOnlineRow = dataRow
                                        onExited: {
                                            if (root.hoveredOnlineRow === dataRow)
                                                root.hoveredOnlineRow = -1
                                        }
                                        onClicked: {
                                            root.mode = "online"
                                            root.selectedOnlineIndex = dataRow
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // 自定义 IP
                RowLayout {
                    width: parent.width
                    spacing: 12

                    DialogRadio {
                        groupValue: root.mode
                        value: "custom"
                        labelText: qsTr("自定义IP地址（真实设备）")
                        onTriggered: root.mode = "custom"
                    }

                    StyledField {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 36
                        text: root.customIp
                        font.family: "Consolas"
                        placeholderText: "192.168.0.1"
                        onTextEdited: {
                            root.customIp = text
                            root.mode = "custom"
                        }
                    }

                    OutlineButton {
                        label: qsTr("刷新")
                        iconName: "refresh"
                        onClicked: root.mode = "custom"
                    }

                    OutlineButton {
                        label: qsTr("修改...")
                        onClicked: root.mode = "custom"
                    }
                }

                // 虚拟设备
                Column {
                    width: parent.width
                    spacing: 12

                    DialogRadio {
                        groupValue: root.mode
                        value: "virtual"
                        labelText: qsTr("添加虚拟设备")
                        onTriggered: root.mode = "virtual"
                    }

                    Item {
                        width: parent.width
                        implicitHeight: root.mode === "virtual" ? virtualPanel.implicitHeight : 0

                        Rectangle {
                            id: virtualPanel
                            anchors.left: parent.left
                            anchors.leftMargin: 24
                            anchors.right: parent.right
                            visible: root.mode === "virtual"
                            radius: 8
                            border.width: 1
                            border.color: root.borderColor
                            color: root.virtualPanelBg
                            implicitHeight: virtualForm.implicitHeight + 32

                        Column {
                            id: virtualForm
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 16
                            spacing: 12

                            RowLayout {
                                width: parent.width
                                spacing: 12

                                Label {
                                    Layout.preferredWidth: 96
                                    text: qsTr("设备名称:")
                                    font.pixelSize: 14
                                    color: Theme.textPrimary
                                }

                                StyledField {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 36
                                    text: root.virtualDeviceName
                                    placeholderText: qsTr("虚拟设备")
                                    onTextEdited: root.virtualDeviceName = text
                                }
                            }

                            RowLayout {
                                width: parent.width
                                spacing: 12

                                Label {
                                    Layout.preferredWidth: 96
                                    text: qsTr("设备型号:")
                                    font.pixelSize: 14
                                    color: Theme.textPrimary
                                }

                                StyledCombo {
                                    Layout.fillWidth: true
                                    model: root.virtualModels
                                    currentIndex: Math.max(0, root.virtualModels.indexOf(root.virtualDeviceModel))
                                    onActivated: root.virtualDeviceModel = root.virtualModels[currentIndex]
                                }
                            }

                            RowLayout {
                                width: parent.width
                                spacing: 12

                                Label {
                                    Layout.preferredWidth: 96
                                    text: qsTr("通道数:")
                                    font.pixelSize: 14
                                    color: Theme.textPrimary
                                }

                                StyledCombo {
                                    Layout.fillWidth: true
                                    model: root.virtualChannelOptions
                                    currentIndex: Math.max(0, root.virtualChannelOptions.indexOf(root.virtualDeviceChannels))
                                    onActivated: root.virtualDeviceChannels = root.virtualChannelOptions[currentIndex]
                                }
                            }
                        }
                    }
                }
                }

                // 启动时自动连接
                RowLayout {
                    width: parent.width
                    spacing: 8

                    CheckBox {
                        id: autoConnectCheck
                        checked: root.autoConnect
                        onToggled: root.autoConnect = checked
                        indicator.width: 16
                        indicator.height: 16
                    }

                    Label {
                        text: qsTr("启动时自动连接")
                        font.pixelSize: 14
                        color: Theme.textPrimary
                    }

                    MouseArea {
                        Layout.fillWidth: true
                        onClicked: autoConnectCheck.toggle()
                    }
                }

                Item { width: 1; height: 24 }
            }
        }

        Rectangle {
            id: footerBar
            width: parent.width
            height: 54
            color: "transparent"

            Rectangle {
                anchors.top: parent.top
                width: parent.width
                height: 1
                color: root.borderColor
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: 24
                anchors.verticalCenter: parent.verticalCenter
                spacing: 12

                OutlineButton {
                    label: qsTr("取消")
                    implicitWidth: 88
                    onClicked: root.triggerCancel()
                }

                Rectangle {
                    width: 88
                    height: 36
                    radius: 8
                    color: confirmMouse.pressed ? "#1D4ED8" : (confirmMouse.containsMouse ? "#1E40AF" : Theme.inesaPrimaryBlue)

                    Label {
                        anchors.centerIn: parent
                        text: qsTr("选择")
                        font.pixelSize: 14
                        color: "#FFFFFF"
                    }

                    MouseArea {
                        id: confirmMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.triggerConfirm()
                    }
                }
            }
        }
    }
}
