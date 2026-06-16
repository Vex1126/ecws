import QtQuick
import QtQuick.Controls
import qtbase
import Ms.GlobalSetting 1.0

Rectangle {
    id: root

    property var host

    visible: host && host.hasUnsavedChanges
    anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined
    anchors.bottom: parent ? parent.bottom : undefined
    anchors.bottomMargin: 32
    width: unsavedRow.implicitWidth + 48
    height: 44
    radius: GsDialogTheme.dialogRadius
    color: GsDialogTheme.warningColor
    z: 10

    SequentialAnimation on opacity {
        running: root.visible
        loops: Animation.Infinite
        NumberAnimation { from: 1.0; to: 0.7; duration: 800 }
        NumberAnimation { from: 0.7; to: 1.0; duration: 800 }
    }

    Row {
        id: unsavedRow
        anchors.centerIn: parent
        spacing: 12

        SVG {
            anchors.verticalCenter: parent.verticalCenter
            width: 20
            height: 20
            iconName: "alert"
            iconColor: "#FFFFFF"
            strokeWidth: GsDialogTheme.iconStrokeWidth
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: qsTr("您有未保存的更改")
            font.pixelSize: 14
            font.weight: Font.Medium
            color: "#FFFFFF"
        }
    }
}
