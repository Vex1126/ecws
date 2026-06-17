import QtQuick
import QtQuick.Controls
import qtbase

/**
 * EcHome / EcAddDeviceDialog style action button (primary fill or outline).
 * Not a Bound component — must keep its own root id for hit-testing and chrome.
 */
Rectangle {
    id: btn

    required property var style

    property string text: ""
    property bool primary: false
    property bool compact: false

    signal clicked()

    readonly property int chromeHeight: style
        ? (compact ? style.buttonHeightCompact : style.buttonHeight)
        : (compact ? 28 : 36)

    implicitHeight: chromeHeight
    implicitWidth: Math.max(compact ? 56 : 72, label.implicitWidth + (compact ? 16 : 32))
    radius: style ? style.buttonRadius : 8
    opacity: enabled ? 1.0 : 0.5

    color: primary
           ? (mouseArea.pressed ? style.buttonPrimaryPressed
              : (mouseArea.containsMouse ? style.buttonPrimaryHover : style.buttonPrimary))
           : (mouseArea.pressed ? style.buttonOutlineBgPressed
              : (mouseArea.containsMouse ? style.buttonOutlineBgHover : style.buttonOutlineBg))

    border.width: primary ? 0 : 1
    border.color: style ? style.buttonOutlineBorder : "#E0E0E0"

    Label {
        id: label
        anchors.centerIn: parent
        text: btn.text
        font.pixelSize: compact ? (style ? style.fontSmall : 12) : (style ? style.buttonFontSize : 14)
        font.weight: primary ? Font.Medium : Font.Normal
        color: primary ? "#FFFFFF" : (style ? style.text : "#333333")
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        z: 1
        hoverEnabled: btn.enabled
        cursorShape: btn.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        enabled: btn.enabled
        onClicked: btn.clicked()
    }
}
