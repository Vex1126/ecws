import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0
import Ms.PrimaryUI 1.0

Rectangle {
    id: root
    radius: 8
    color: root.backgroundColor
    border.width: 1
    border.color: "#1AFFFFFF"
    implicitWidth: 150
    implicitHeight: 120

    property string iconName: "gear"
    property string title: ""
    property string subtitle: ""
    property color backgroundColor: Theme.inesaPrimaryBlue

    signal triggered()

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 10

        SVG {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: root.implicitHeight <= 100 ? 32 : 36
            Layout.preferredHeight: Layout.preferredWidth
            iconName: root.iconName
            iconColor: "#FFFFFF"
            strokeWidth: 1.5
        }

        Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.title
            font.pixelSize: 14
            font.weight: Font.Medium
            color: "#FFFFFF"
            elide: Text.ElideRight
        }

        Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.subtitle
            font.pixelSize: 12
            color: "#EAF4FF"
            elide: Text.ElideRight
        }
    }

    MouseArea {
        id: cardMouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.triggered()
    }

    opacity: cardMouseArea.pressed ? 0.88 : (cardMouseArea.containsMouse ? 0.92 : 1.0)
}

