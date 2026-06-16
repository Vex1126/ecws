import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.RealtimeMonitor 1.0

Rectangle {
    property var host

    Layout.fillWidth: true
    Layout.preferredHeight: 36
    Layout.maximumHeight: 36
    color: host && host.channelState && host.channelState.isError ? "#0DF53F3F" : "#4DF5F5F5"
    border.width: host && host.channelState && host.channelState.isError ? 1 : 0
    border.color: "#4DF53F3F"

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 8

        SVG {
            width: 14
            height: 14
            iconName: host && host.channelState && host.channelState.isError ? "alert" : "info"
            iconColor: host && host.channelState && host.channelState.isError
                       ? RmDialogTheme.dangerColor : RmDialogTheme.primaryColor
        }

        Flickable {
            id: logFlick
            Layout.fillWidth: true
            Layout.fillHeight: parent.height
            clip: true
            contentWidth: logRow.implicitWidth
            contentHeight: height
            boundsBehavior: Flickable.StopAtBounds

            Row {
                id: logRow
                height: parent.height
                spacing: 24
                anchors.verticalCenter: parent.verticalCenter

                Repeater {
                    model: RealtimeMonitorStore.channelLogs
                    delegate: Label {
                        required property var modelData
                        required property int index
                        text: String(modelData)
                        font.pixelSize: 11
                        color: index === (RealtimeMonitorStore.channelLogs.length - 1)
                               ? RmDialogTheme.fgColor : RmDialogTheme.mutedColor
                    }
                }

                Label {
                    visible: !RealtimeMonitorStore.channelLogs || RealtimeMonitorStore.channelLogs.length === 0
                    text: qsTr("暂无消息")
                    font.pixelSize: 11
                    color: RmDialogTheme.mutedColor
                }
            }

            Component.onCompleted: contentX = contentWidth - width
            onContentWidthChanged: contentX = contentWidth - width
        }
    }

    Rectangle {
        anchors.top: parent.top
        width: parent.width
        height: 1
        color: RmDialogTheme.borderColor
    }
}
