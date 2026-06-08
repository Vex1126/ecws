pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import qtbase

/**
 * EcHome / EcAddDeviceDialog style action button (primary fill or outline).
 */
Rectangle {
    id: root

    required property var style

    property string text: ""
    property bool primary: false
    property bool compact: false

    signal clicked()

    implicitHeight: compact ? style.buttonHeightCompact : style.buttonHeight
    implicitWidth: Math.max(compact ? 56 : 72, label.implicitWidth + (compact ? 16 : 32))
    radius: style.buttonRadius
    opacity: enabled ? 1.0 : 0.5

    color: primary
           ? (mouseArea.pressed ? style.buttonPrimaryPressed
              : (mouseArea.containsMouse ? style.buttonPrimaryHover : style.buttonPrimary))
           : (mouseArea.pressed ? style.buttonOutlineBgPressed
              : (mouseArea.containsMouse ? style.buttonOutlineBgHover : style.buttonOutlineBg))

    border.width: primary ? 0 : 1
    border.color: style.buttonOutlineBorder

    Label {
        id: label
        anchors.centerIn: parent
        text: root.text
        font.pixelSize: compact ? style.fontSmall : style.buttonFontSize
        font.weight: primary ? Font.Medium : Font.Normal
        color: primary ? "#FFFFFF" : style.text
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: root.enabled
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        enabled: root.enabled
        onClicked: root.clicked()
    }
}
