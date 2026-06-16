import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.GlobalSetting 1.0

RowLayout {
    id: root

    property var host

    width: parent ? parent.width : implicitWidth
    spacing: 0

    RowLayout {
        spacing: 12

        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: 36
            Layout.preferredHeight: 36
            radius: GsDialogTheme.dialogRadius
            color: backMouse.containsMouse ? GsDialogTheme.backHoverBg : GsDialogTheme.backBg

            SVG {
                anchors.centerIn: parent
                width: 20
                height: 20
                iconName: "chevronLeft"
                iconColor: GsDialogTheme.fgColor
                strokeWidth: GsDialogTheme.iconStrokeWidth
            }

            MouseArea {
                id: backMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: if (host) host.backRequested()
            }
        }

        ColumnLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: 4

            Label {
                text: qsTr("全局设置")
                font.pixelSize: 18
                font.weight: Font.Medium
                color: GsDialogTheme.fgColor
            }

            Label {
                text: qsTr("配置和实验相关的系统参数")
                font.pixelSize: 14
                color: GsDialogTheme.mutedColor
            }
        }
    }

    Item { Layout.fillWidth: true }

    RowLayout {
        spacing: 12

        Rectangle {
            Layout.preferredWidth: resetRow.implicitWidth + 32
            Layout.preferredHeight: 36
            radius: GsDialogTheme.dialogRadius
            color: resetMouse.containsMouse ? GsDialogTheme.mutedBg : GsDialogTheme.dialogBg
            border.width: 1
            border.color: GsDialogTheme.borderColor

            Row {
                id: resetRow
                anchors.centerIn: parent
                spacing: 8

                SVG {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 16
                    height: 16
                    iconName: "refresh"
                    iconColor: GsDialogTheme.fgColor
                    strokeWidth: GsDialogTheme.iconStrokeWidth
                }

                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("恢复默认")
                    font.pixelSize: 14
                    color: GsDialogTheme.fgColor
                }
            }

            MouseArea {
                id: resetMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: if (host) host.openResetDialog()
            }
        }

        Rectangle {
            Layout.preferredWidth: saveRow.implicitWidth + 32
            Layout.preferredHeight: 36
            radius: GsDialogTheme.dialogRadius
            color: host && host.hasUnsavedChanges
                   ? (saveMouse.containsMouse ? GsDialogTheme.primaryHover : GsDialogTheme.primaryColor)
                   : GsDialogTheme.mutedBg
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
                    iconColor: host && host.hasUnsavedChanges ? "#FFFFFF" : GsDialogTheme.mutedColor
                    strokeWidth: GsDialogTheme.iconStrokeWidth
                }

                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("保存配置")
                    font.pixelSize: 14
                    color: host && host.hasUnsavedChanges ? "#FFFFFF" : GsDialogTheme.mutedColor
                }
            }

            MouseArea {
                id: saveMouse
                anchors.fill: parent
                hoverEnabled: host && host.hasUnsavedChanges
                cursorShape: host && host.hasUnsavedChanges ? Qt.PointingHandCursor : Qt.ArrowCursor
                enabled: host && host.hasUnsavedChanges
                onClicked: if (host) host.handleSave()
            }
        }
    }
}
