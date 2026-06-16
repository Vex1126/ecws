import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.MethodLibrary 1.0

RowLayout {
    id: root

    property var host

    Layout.fillWidth: true
    Layout.preferredHeight: 64
    Layout.leftMargin: 24
    Layout.rightMargin: 24
    spacing: 12

    Rectangle {
        Layout.preferredWidth: resetRow.implicitWidth + 32
        Layout.preferredHeight: 36
        radius: MlDialogTheme.dialogRadius
        color: resetMouse.containsMouse ? MlDialogTheme.mutedBg : MlDialogTheme.dialogBg
        border.width: 1
        border.color: MlDialogTheme.borderColor

        Row {
            id: resetRow
            anchors.centerIn: parent
            spacing: 8

            SVG {
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                iconName: "refresh"
                iconColor: MlDialogTheme.fgColor
                strokeWidth: MlDialogTheme.iconStrokeWidth
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("重置")
                font.pixelSize: 14
                color: MlDialogTheme.fgColor
            }
        }

        MouseArea {
            id: resetMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (host) host.resetValues()
        }
    }

    Item { Layout.fillWidth: true }

    Rectangle {
        Layout.preferredWidth: cancelBtn.implicitWidth + 48
        Layout.preferredHeight: 36
        radius: MlDialogTheme.dialogRadius
        color: cancelMouse.containsMouse ? MlDialogTheme.mutedBg : MlDialogTheme.dialogBg
        border.width: 1
        border.color: MlDialogTheme.borderColor

        Label {
            id: cancelBtn
            anchors.centerIn: parent
            text: qsTr("取消")
            font.pixelSize: 14
            color: MlDialogTheme.fgColor
        }

        MouseArea {
            id: cancelMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (host) host.close()
        }
    }

    Rectangle {
        Layout.preferredWidth: saveRow.implicitWidth + 48
        Layout.preferredHeight: 36
        radius: MlDialogTheme.dialogRadius
        color: saveMouse.containsMouse ? MlDialogTheme.primaryHover : MlDialogTheme.primaryColor

        Row {
            id: saveRow
            anchors.centerIn: parent
            spacing: 8

            SVG {
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                iconName: "save"
                iconColor: "#FFFFFF"
                strokeWidth: MlDialogTheme.iconStrokeWidth
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("保存参数")
                font.pixelSize: 14
                color: "#FFFFFF"
            }
        }

        MouseArea {
            id: saveMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (host) host.saveParameters()
        }
    }
}
