import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.GlobalSetting 1.0

Rectangle {
    id: root

    property var host

    width: parent ? parent.width : implicitWidth
    visible: host && host.activeDeviceVisible
    height: visible ? deviceRow.implicitHeight + 32 : 0
    radius: GsDialogTheme.dialogRadius
    color: GsDialogTheme.dialogBg
    border.width: 1
    border.color: GsDialogTheme.borderColor

    RowLayout {
        id: deviceRow
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        Rectangle {
            Layout.preferredWidth: 36
            Layout.preferredHeight: 36
            radius: GsDialogTheme.dialogRadius
            color: host && host.activeDeviceOnline ? GsDialogTheme.successTint : GsDialogTheme.offlineTint

            SVG {
                anchors.centerIn: parent
                width: 20
                height: 20
                iconName: "zap"
                iconColor: host && host.activeDeviceOnline ? GsDialogTheme.successColor : GsDialogTheme.mutedColor
                strokeWidth: GsDialogTheme.iconStrokeWidth
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Label {
                text: host ? host.activeDeviceTitle : ""
                font.pixelSize: 14
                font.weight: Font.Medium
                color: GsDialogTheme.fgColor
            }

            Label {
                text: host ? host.activeDeviceDetail : ""
                font.pixelSize: 12
                color: GsDialogTheme.mutedColor
            }
        }

        Rectangle {
            Layout.preferredWidth: onlineBadge.implicitWidth + 24
            Layout.preferredHeight: 30
            radius: GsDialogTheme.dialogRadius
            color: host && host.activeDeviceOnline ? GsDialogTheme.successBg : GsDialogTheme.offlineBg
            border.width: 1
            border.color: host && host.activeDeviceOnline ? GsDialogTheme.successBorder : GsDialogTheme.offlineBorder

            Label {
                id: onlineBadge
                anchors.centerIn: parent
                text: host && host.activeDeviceOnline
                      ? String(host.activeDevice.status_label || qsTr("在线"))
                      : qsTr("离线")
                font.pixelSize: 13
                font.weight: Font.Medium
                color: host && host.activeDeviceOnline ? GsDialogTheme.successColor : GsDialogTheme.mutedColor
            }
        }
    }
}
