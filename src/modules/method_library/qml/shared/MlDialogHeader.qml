import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.MethodLibrary 1.0

Item {
    id: headerRoot

    property string title: ""
    property string subtitle: ""
    property int closeButtonSize: subtitle.length > 0 ? 32 : 36

    signal closeClicked()

    Layout.fillWidth: true
    Layout.preferredHeight: subtitle.length > 0 ? 72 : 44
    Layout.leftMargin: 24
    Layout.rightMargin: 24
    Layout.topMargin: 16
    Layout.bottomMargin: 16

    ColumnLayout {
        anchors.left: parent.left
        anchors.right: closeBtn.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Label {
            Layout.fillWidth: true
            text: headerRoot.title
            font.pixelSize: 18
            font.weight: Font.Medium
            color: MlDialogTheme.fgColor
        }

        Label {
            Layout.fillWidth: true
            visible: headerRoot.subtitle.length > 0
            text: headerRoot.subtitle
            font.pixelSize: 14
            color: MlDialogTheme.mutedColor
            elide: Text.ElideRight
        }
    }

    Rectangle {
        id: closeBtn
        anchors.right: parent.right
        anchors.top: parent.top
        width: headerRoot.closeButtonSize
        height: headerRoot.closeButtonSize
        radius: MlDialogTheme.dialogRadius
        color: closeMouse.containsMouse ? MlDialogTheme.mutedBg : "transparent"

        SVG {
            anchors.centerIn: parent
            width: 20
            height: 20
            iconName: "close"
            iconColor: MlDialogTheme.mutedColor
            strokeWidth: MlDialogTheme.iconStrokeWidth
        }

        MouseArea {
            id: closeMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: headerRoot.closeClicked()
        }
    }
}
