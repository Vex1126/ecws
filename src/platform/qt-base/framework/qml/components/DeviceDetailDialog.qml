import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

Popup {
    id: deviceDetailDialog
    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.NoAutoClose
    padding: 0
    margins: 0

    width: 520
    height: 400
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - height) / 2) : 0

    property string deviceName: "设备"
    property bool connected: true
    property string lastUpdate: ""

    background: Rectangle {
        radius: 4
        color: "#FFFFFF"
        border.color: "#E0E0E0"
        border.width: 1
    }

    contentItem: Item {
        implicitWidth: 520
        implicitHeight: 400

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                color: "#3399FF"
                radius: 4

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 12
                    spacing: 8

                    Rectangle {
                        width: 8
                        height: 8
                        radius: 4
                        color: deviceDetailDialog.connected ? "#2ecc71" : "#999999"
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Text {
                        text: deviceDetailDialog.deviceName + " - 设备详情"
                        font.pixelSize: Theme.fontSizeBody
                        font.bold: true
                        color: "#FFFFFF"
                        Layout.fillWidth: true
                    }

                    MouseArea {
                        width: 24
                        height: 24
                        Layout.alignment: Qt.AlignVCenter
                        cursorShape: Qt.PointingHandCursor
                        onClicked: deviceDetailDialog.close()

                        Text {
                            anchors.centerIn: parent
                            text: "✕"
                            font.pixelSize: 16
                            color: "#FFFFFF"
                        }
                    }
                }
            }

            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                ColumnLayout {
                    width: 520
                    spacing: 0

                    DeviceDetailSectionHeader { title: "设备参数" }
                    DeviceDetailSectionHeader { title: "基本信息"; isSub: true }
                    Repeater {
                        model: [
                            { name: "设备名称", value: deviceDetailDialog.deviceName },
                            { name: "连接状态", value: deviceDetailDialog.connected ? "已连接" : "未连接" }
                        ]
                        delegate: DeviceDetailParamRow {
                            paramName: modelData.name
                            paramValue: modelData.value
                            rowIndex: index
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 52
                color: "#FFFFFF"

                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 1
                    color: "#E0E0E0"
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    spacing: 12

                    Text {
                        text: "最后更新: " + (deviceDetailDialog.lastUpdate || "-")
                        font.pixelSize: Theme.fontSizeCaption
                        color: Theme.textPrimary
                        Layout.fillWidth: true
                    }

                    FigmaButton {
                        text: "关闭"
                        Layout.preferredWidth: 80
                        Layout.preferredHeight: 32
                        onClicked: deviceDetailDialog.close()
                    }
                }
            }
        }
    }
}
