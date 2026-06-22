import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

ScrollView {
    id: root
    clip: true

    property string protocolType: "串口"
    property string serialPort: "COM1"
    property string baudRate: "9600"
    property string dataBits: "8"
    property string stopBits: "1"
    property string parity: "None"
    property string serialTimeout: "5000"
    property string ipAddress: "192.168.1.100"
    property string portNumber: "8080"
    property string tcpTimeout: "5000"
    property bool autoReconnect: true

    readonly property string _mod: "instrument_comm"

    function loadFromDb() {
        if (typeof databaseManager === "undefined" || !databaseManager) return
        var s = databaseManager.getSettingsByModule(_mod)
        if (!s) return
        protocolType = s["instrument_comm.protocol_type"] || "串口"
        serialPort = s["instrument_comm.serial_port"] || "COM1"
        baudRate = s["instrument_comm.baud_rate"] || "9600"
        dataBits = s["instrument_comm.data_bits"] || "8"
        stopBits = s["instrument_comm.stop_bits"] || "1"
        parity = s["instrument_comm.parity"] || "None"
        serialTimeout = s["instrument_comm.serial_timeout"] || "5000"
        ipAddress = s["instrument_comm.ip_address"] || "192.168.1.100"
        portNumber = s["instrument_comm.port_number"] || "8080"
        tcpTimeout = s["instrument_comm.tcp_timeout"] || "5000"
        autoReconnect = (s["instrument_comm.auto_reconnect"] || "1") === "1"
    }

    function saveToDb() {
        if (typeof databaseManager === "undefined" || !databaseManager) return false
        databaseManager.setSetting("instrument_comm.protocol_type", protocolType)
        databaseManager.setSetting("instrument_comm.serial_port", serialPort)
        databaseManager.setSetting("instrument_comm.baud_rate", baudRate)
        databaseManager.setSetting("instrument_comm.data_bits", dataBits)
        databaseManager.setSetting("instrument_comm.stop_bits", stopBits)
        databaseManager.setSetting("instrument_comm.parity", parity)
        databaseManager.setSetting("instrument_comm.serial_timeout", serialTimeout)
        databaseManager.setSetting("instrument_comm.ip_address", ipAddress)
        databaseManager.setSetting("instrument_comm.port_number", portNumber)
        databaseManager.setSetting("instrument_comm.tcp_timeout", tcpTimeout)
        databaseManager.setSetting("instrument_comm.auto_reconnect", autoReconnect ? "1" : "0")
        return true
    }

    Component.onCompleted: loadFromDb()

    ColumnLayout {
        width: root.availableWidth - 20
        spacing: Theme.spacingXL

        Text {
            Layout.fillWidth: true
            text: "仪器通信配置"
            font.pixelSize: Theme.fontSizeH3
            font.bold: true
            color: Theme.textPrimary
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Theme.borderColor
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingL

            Text {
                Layout.fillWidth: true
                text: "通信协议"
                font.pixelSize: Theme.fontSizeSmall + 2
                font.bold: true
                color: Theme.textPrimary
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderColor
            }

            FormComboBox {
                Layout.fillWidth: true
                label: "协议类型"
                model: ["串口", "TCP/IP"]
                currentIndex: protocolType === "TCP/IP" ? 1 : 0
                textRole: ""
                onActivated: function(idx) {
                    root.protocolType = idx === 1 ? "TCP/IP" : "串口"
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: Theme.spacingL
                rowSpacing: Theme.spacingM
                visible: root.protocolType === "串口"

                FormComboBox {
                    Layout.fillWidth: true
                    label: "串口号"
                    model: ["COM1", "COM2", "COM3", "COM4"]
                    currentIndex: Math.max(0, ["COM1", "COM2", "COM3", "COM4"].indexOf(root.serialPort))
                    textRole: ""
                    onActivated: function(idx) { root.serialPort = ["COM1", "COM2", "COM3", "COM4"][idx] }
                }
                FormComboBox {
                    Layout.fillWidth: true
                    label: "波特率"
                    model: ["9600", "19200", "38400", "57600", "115200"]
                    currentIndex: Math.max(0, ["9600", "19200", "38400", "57600", "115200"].indexOf(root.baudRate))
                    textRole: ""
                    onActivated: function(idx) { root.baudRate = ["9600", "19200", "38400", "57600", "115200"][idx] }
                }
                FormComboBox {
                    Layout.fillWidth: true
                    label: "数据位"
                    model: ["5", "6", "7", "8"]
                    currentIndex: Math.max(0, ["5", "6", "7", "8"].indexOf(root.dataBits))
                    textRole: ""
                    onActivated: function(idx) { root.dataBits = ["5", "6", "7", "8"][idx] }
                }
                FormComboBox {
                    Layout.fillWidth: true
                    label: "停止位"
                    model: ["1", "1.5", "2"]
                    currentIndex: Math.max(0, ["1", "1.5", "2"].indexOf(root.stopBits))
                    textRole: ""
                    onActivated: function(idx) { root.stopBits = ["1", "1.5", "2"][idx] }
                }
                FormComboBox {
                    Layout.fillWidth: true
                    label: "校验位"
                    model: ["None", "Odd", "Even", "Mark", "Space"]
                    currentIndex: Math.max(0, ["None", "Odd", "Even", "Mark", "Space"].indexOf(root.parity))
                    textRole: ""
                    onActivated: function(idx) { root.parity = ["None", "Odd", "Even", "Mark", "Space"][idx] }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    RowLayout {
                        spacing: 0
                        Text {
                            text: "串口超时 (ms)"
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.textPrimary
                        }
                    }
                    FigmaTextField {
                        id: serialTimeoutField
                        Layout.fillWidth: true
                        Layout.preferredHeight: 40
                        verticalAlignment: Text.AlignVCenter
                        text: root.serialTimeout
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.inputTextColor
                        placeholderTextColor: Theme.inputPlaceholderTextColor
                        onTextChanged: root.serialTimeout = text
                        background: Rectangle {
                            color: Theme.surfaceColor
                            border.color: "#c0c0c0"
                            border.width: 1
                            radius: Theme.radiusSmall
                        }
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: Theme.spacingL
                rowSpacing: Theme.spacingM
                visible: root.protocolType === "TCP/IP"

                FormTextField {
                    id: ipField
                    Layout.fillWidth: true
                    label: "IP地址"
                    text: root.ipAddress
                    placeholderText: "192.168.1.102"
                    hint: "格式示例: 192.168.1.102"
                }
                Binding { target: root; property: "ipAddress"; value: ipField.text }
                FormTextField {
                    id: portField
                    Layout.fillWidth: true
                    label: "端口号"
                    text: root.portNumber
                }
                Binding { target: root; property: "portNumber"; value: portField.text }
                FormTextField {
                    id: tcpTimeoutField
                    Layout.fillWidth: true
                    Layout.columnSpan: 2
                    label: "超时时间 (ms)"
                    text: root.tcpTimeout
                    hint: "单位:秒,范围5-60"
                }
                Binding { target: root; property: "tcpTimeout"; value: tcpTimeoutField.text }
            }

            Text {
                Layout.fillWidth: true
                Layout.topMargin: Theme.spacingL
                text: "连接选项"
                font.pixelSize: Theme.fontSizeSmall + 2
                font.bold: true
                color: Theme.textPrimary
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderColor
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                Item { Layout.preferredWidth: 8 }
                FigmaCheckBox {
                    implicitWidth: 8
                    implicitHeight: 8
                    checked: root.autoReconnect
                    onToggled: root.autoReconnect = checked
                }
                Text {
                    text: "自动重新连接"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textPrimary
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Theme.borderColor
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Theme.spacingXL
            spacing: Theme.spacingM

            IconButton {
                iconName: "refresh"
                text: "恢复默认"
                backgroundColor: "#757575"
                onClicked: {
                    if (typeof databaseManager !== "undefined" && databaseManager)
                        databaseManager.removeSettingsByModule(root._mod)
                    loadFromDb()
                }
            }
            Item { Layout.fillWidth: true }
            FigmaButton {
                text: "取消"
                onClicked: loadFromDb()
            }
            IconButton {
                iconName: "save"
                text: "应用设置"
                onClicked: {
                    if (saveToDb()) loadFromDb()
                }
            }
        }
    }
}
