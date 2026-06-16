import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.RealtimeMonitor 1.0

Item {
    property var host

    Layout.fillWidth: true
    Layout.fillHeight: true

    anchors.fill: parent

    ColumnLayout {
        anchors.centerIn: parent
        width: Math.min(parent.width - 48, 360)
        spacing: 16

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            width: 64
            height: 64
            radius: 32
            color: "#66F5F5F5"

            SVG {
                anchors.centerIn: parent
                width: 32
                height: 32
                iconName: "activity"
                iconColor: RmDialogTheme.mutedColor
                opacity: 0.4
            }
        }

        Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: qsTr("当前通道 %1 暂无运行实验序列").arg(host ? host.activeChannel + 1 : 1)
            font.pixelSize: 16
            font.weight: Font.Medium
            color: RmDialogTheme.fgColor
            wrapMode: Text.WordWrap
        }

        Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: qsTr("该通道当前没有正在执行的实验序列，可通过以下方式快速开始")
            font.pixelSize: 14
            color: RmDialogTheme.mutedColor
            wrapMode: Text.WordWrap
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            Layout.topMargin: 8
            radius: RmDialogTheme.dialogRadius
            color: newSeqMouse.containsMouse ? RmDialogTheme.primaryHover : RmDialogTheme.primaryColor

            RowLayout {
                anchors.centerIn: parent
                spacing: 8

                SVG { width: 16; height: 16; iconName: "plus"; iconColor: "#FFFFFF" }
                Label { text: qsTr("新建实验序列"); font.pixelSize: 14; color: "#FFFFFF" }
            }

            MouseArea {
                id: newSeqMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: if (host) host.goToSequenceRequested(host.activeChannel)
            }
        }
    }
}
