import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

Rectangle {
    id: root
    color: "#FFFFFF"
    border.width: 1
    border.color: Theme.borderColor

    property var devices: []
    property string selectedDeviceId: ""
    property string activeDeviceId: ""
    property bool locked: false

    signal deviceSelected(string deviceId)
    signal activeToggleRequested(string deviceId)
    signal addDeviceRequested()

    readonly property int onlineCount: {
        var n = 0
        for (var i = 0; i < devices.length; ++i) {
            if (String(devices[i].status) === "online")
                n++
        }
        return n
    }
    readonly property int offlineCount: Math.max(0, devices.length - onlineCount)

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 112
            color: "#FFFFFF"
            border.width: 0

            Column {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                anchors.topMargin: 12
                spacing: 8

                RowLayout {
                    width: parent.width

                    Label {
                        Layout.fillWidth: true
                        text: qsTr("设备列表")
                        font.pixelSize: 16
                        font.weight: Font.Medium
                        color: Theme.textPrimary
                    }

                    Rectangle {
                        width: 28
                        height: 28
                        radius: 6
                        color: addMouse.containsMouse ? "#EEF2F7" : "transparent"

                        SVG {
                            anchors.centerIn: parent
                            width: 14
                            height: 14
                            iconName: "plus"
                            iconColor: Theme.inesaPrimaryBlue
                            strokeWidth: 1.5
                        }

                        MouseArea {
                            id: addMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.addDeviceRequested()
                        }
                    }
                }

                Label {
                    text: qsTr("在线: %1  •  离线: %2  •  总计: %3").arg(root.onlineCount).arg(root.offlineCount).arg(root.devices.length)
                    font.pixelSize: 12
                    color: Theme.textSecondary
                }

                Rectangle {
                    visible: root.locked
                    width: parent.width
                    height: 28
                    radius: 6
                    border.width: 1
                    border.color: "#FBBF24"
                    color: "#FFFBEB"

                    Row {
                        anchors.centerIn: parent
                        spacing: 6
                        SVG {
                            width: 12
                            height: 12
                            iconName: "lock"
                            iconColor: "#D97706"
                            strokeWidth: 1.5
                        }
                        Label {
                            text: qsTr("设备运行中，激活状态已锁定")
                            font.pixelSize: 11
                            color: "#D97706"
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: "#FFFFFF"
            border.width: 0

            Flickable {
                anchors.fill: parent
                anchors.margins: 10
                clip: true
                contentWidth: width
                contentHeight: listCol.implicitHeight

                Column {
                    id: listCol
                    width: parent.width
                    spacing: 8

                    Repeater {
                        model: root.devices

                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool selected: String(modelData.id) === root.selectedDeviceId
                            readonly property bool activated: String(modelData.id) === root.activeDeviceId

                            width: listCol.width
                            height: 86
                            radius: 8
                            border.width: 1
                            border.color: selected ? "#8CB6E9" : Theme.borderColor
                            color: selected ? "#F1F6FC" : "#F8FAFD"

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 10

                                Rectangle {
                                    width: 22
                                    height: 22
                                    radius: 11
                                    color: "transparent"

                                    SVG {
                                        anchors.centerIn: parent
                                        width: 18
                                        height: 18
                                        iconName: activated ? "checkCircle" : "circle"
                                        iconColor: activated ? Theme.inesaPrimaryBlue : Theme.textSecondary
                                        strokeWidth: 1.5
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: String(modelData.status) === "online" && !root.locked
                                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: root.activeToggleRequested(String(modelData.id))
                                    }
                                }

                                Rectangle {
                                    width: 26
                                    height: 26
                                    radius: 6
                                    color: String(modelData.status) === "online" ? "#ECFDF3" : "#F1F5F9"

                                    SVG {
                                        anchors.centerIn: parent
                                        width: 14
                                        height: 14
                                        iconName: String(modelData.status) === "online" ? "wifi" : "wifiOff"
                                        iconColor: String(modelData.status) === "online" ? Theme.successColor : Theme.textSecondary
                                        strokeWidth: 1.5
                                    }
                                }

                                Column {
                                    Layout.fillWidth: true
                                    spacing: 3

                                    RowLayout {
                                        width: parent.width
                                        Label {
                                            Layout.fillWidth: true
                                            text: String(modelData.name || "-")
                                            font.pixelSize: 13
                                            font.weight: Font.Medium
                                            color: Theme.textPrimary
                                            elide: Text.ElideRight
                                        }
                                        Rectangle {
                                            visible: activated
                                            radius: 4
                                            border.width: 1
                                            border.color: "#93C5FD"
                                            color: "#DBEAFE"
                                            implicitWidth: 48
                                            implicitHeight: 18
                                            Label {
                                                anchors.centerIn: parent
                                                text: qsTr("已激活")
                                                font.pixelSize: 11
                                                color: Theme.inesaPrimaryBlue
                                            }
                                        }
                                    }

                                    Label {
                                        text: String(modelData.id || "-")
                                        font.pixelSize: 11
                                        color: Theme.textSecondary
                                    }

                                    Row {
                                        spacing: 6
                                        Rectangle {
                                            radius: 4
                                            border.width: 1
                                            border.color: String(modelData.status) === "online" ? "#86EFAC" : "#CBD5E1"
                                            color: String(modelData.status) === "online" ? "#DCFCE7" : "#F1F5F9"
                                            implicitHeight: 18
                                            implicitWidth: 34
                                            Label {
                                                anchors.centerIn: parent
                                                text: String(modelData.status) === "online" ? qsTr("在线") : qsTr("离线")
                                                font.pixelSize: 11
                                                color: String(modelData.status) === "online" ? Theme.successColor : Theme.textSecondary
                                            }
                                        }
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.deviceSelected(String(modelData.id))
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 56
            color: "#FFFFFF"
            border.width: 1
            border.color: Theme.borderColor

            Rectangle {
                anchors.fill: parent
                anchors.margins: 12
                radius: 8
                color: Theme.inesaPrimaryBlue

                Row {
                    anchors.centerIn: parent
                    spacing: 6
                    SVG {
                        width: 14
                        height: 14
                        iconName: "plus"
                        iconColor: "#FFFFFF"
                        strokeWidth: 1.5
                    }
                    Label {
                        text: qsTr("添加设备")
                        color: "#FFFFFF"
                        font.pixelSize: 14
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.addDeviceRequested()
                }
            }
        }
    }
}
