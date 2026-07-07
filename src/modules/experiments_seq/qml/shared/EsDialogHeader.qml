import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.ExperimentsSeq 1.0

Item {
    id: headerRoot

    property string title: ""
    property string subtitle: ""
    property int closeButtonSize: subtitle.length > 0 ? 32 : 36

    signal closeClicked()

    Layout.fillWidth: true
    Layout.preferredHeight: subtitle.length > 0 ? 52 : 44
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
            color: EsDialogTheme.fgColor
        }

        Label {
            Layout.fillWidth: true
            visible: headerRoot.subtitle.length > 0
            text: headerRoot.subtitle
            font.pixelSize: 14
            color: EsDialogTheme.mutedColor
            elide: Text.ElideRight
        }
    }

    Rectangle {
        id: closeBtn
        anchors.right: parent.right
        anchors.top: parent.top
        width: headerRoot.closeButtonSize
        height: headerRoot.closeButtonSize
        radius: EsDialogTheme.dialogRadius
        color: closeMouse.containsMouse ? EsDialogTheme.mutedBg : "transparent"

        SVG {
            anchors.centerIn: parent
            width: 20
            height: 20
            iconName: "close"
            iconColor: EsDialogTheme.mutedColor
            strokeWidth: EsDialogTheme.iconStrokeWidth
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
