import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

FigmaButton {
    id: iconButton

    property string iconName: "save"
    property color backgroundColor: "#2242D9"
    property color textColor: "#FFFFFF"
    property color hoverColor: Qt.lighter(backgroundColor, 1.15)
    property color pressedColor: Qt.darker(backgroundColor, 1.1)

    implicitHeight: 36
    implicitWidth: Math.max(120, 18 + 8 + textMetrics.width + 24)

    TextMetrics {
        id: textMetrics
        font.pixelSize: Theme.fontSizeSmall
        text: iconButton.text
    }

    contentItem: RowLayout {
        spacing: 8
        SVG {
            Layout.preferredWidth: 18
            Layout.preferredHeight: 18
            Layout.alignment: Qt.AlignVCenter
            iconName: iconButton.iconName
            iconColor: iconButton.textColor
            visible: iconButton.iconName !== ""
        }
        Text {
            text: iconButton.text
            font.pixelSize: Theme.fontSizeSmall
            color: iconButton.textColor
            Layout.alignment: Qt.AlignVCenter
            visible: iconButton.text !== ""
        }
    }

    background: Rectangle {
        implicitWidth: Math.max(120, 18 + 8 + (iconButton.textMetrics ? iconButton.textMetrics.width : 0) + 24)
        implicitHeight: 36
        radius: 8
        color: iconButton.pressed ? iconButton.pressedColor : (iconButton.hovered ? iconButton.hoverColor : iconButton.backgroundColor)
        border.color: "#1565c0"
        border.width: 1
        clip: true
    }

    hoverEnabled: true

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.NoButton
    }
}
