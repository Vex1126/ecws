import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.RealtimeMonitor 1.0

Rectangle {
    id: root

    property var host

    Layout.fillWidth: true
    Layout.preferredHeight: 52
    Layout.maximumHeight: 52
    color: RmDialogTheme.cardBg

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 0

        Rectangle {
            Layout.preferredWidth: 32
            Layout.preferredHeight: 32
            radius: RmDialogTheme.dialogRadius
            color: backMouse.containsMouse ? RmDialogTheme.mutedBg : "transparent"

            SVG {
                anchors.centerIn: parent
                width: 16
                height: 16
                iconName: "chevronLeft"
                iconColor: RmDialogTheme.mutedColor
            }

            MouseArea {
                id: backMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: if (host) host.backRequested()
            }
        }

        Label {
            text: qsTr("实时监控")
            font.pixelSize: 15
            font.weight: Font.Medium
            color: RmDialogTheme.fgColor
            Layout.leftMargin: 8
            Layout.rightMargin: 16
        }

        Row {
            Layout.fillWidth: true
            Layout.preferredHeight: 52
            spacing: 0
            clip: true

            Repeater {
                model: host ? host.channels : []

                delegate: Rectangle {
                    required property var modelData

                    height: 52
                    width: tabRow.implicitWidth + 32
                    color: "transparent"

                    Row {
                        id: tabRow
                        anchors.centerIn: parent
                        spacing: 8

                        Label {
                            anchors.verticalCenter: parent.verticalCenter
                            text: qsTr("通道 %1").arg(Number(modelData.channelId) + 1)
                            font.pixelSize: 13
                            color: host && host.activeChannel === Number(modelData.channelId)
                                   ? RmDialogTheme.primaryColor : RmDialogTheme.mutedColor
                            font.weight: host && host.activeChannel === Number(modelData.channelId) ? Font.Medium : Font.Normal
                        }

                        SVG {
                            visible: modelData.isError === true
                            anchors.verticalCenter: parent.verticalCenter
                            width: 12
                            height: 12
                            iconName: "alert"
                            iconColor: RmDialogTheme.dangerColor
                        }

                        Rectangle {
                            visible: !modelData.isError && modelData.isRunning && !modelData.isPaused
                            anchors.verticalCenter: parent.verticalCenter
                            width: 6
                            height: 6
                            radius: 3
                            color: RmDialogTheme.successColor
                            SequentialAnimation on opacity {
                                running: visible
                                loops: Animation.Infinite
                                NumberAnimation { to: 0.35; duration: 700 }
                                NumberAnimation { to: 1.0; duration: 700 }
                            }
                        }

                        Rectangle {
                            visible: !modelData.isError && modelData.isRunning && modelData.isPaused
                            anchors.verticalCenter: parent.verticalCenter
                            width: 6
                            height: 6
                            radius: 3
                            color: RmDialogTheme.warningColor
                        }

                        Rectangle {
                            visible: !modelData.isError && !modelData.isRunning
                            anchors.verticalCenter: parent.verticalCenter
                            width: 6
                            height: 6
                            radius: 3
                            color: "#4D86909C"
                        }
                    }

                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 2
                        radius: 1
                        color: host && host.activeChannel === Number(modelData.channelId)
                               ? RmDialogTheme.primaryColor : "transparent"
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: RealtimeMonitorStore.activeChannel = Number(modelData.channelId)
                    }
                }
            }
        }
    }

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: RmDialogTheme.borderColor
    }
}
