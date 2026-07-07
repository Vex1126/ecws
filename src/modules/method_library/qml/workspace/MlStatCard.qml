import QtQuick
import QtQuick.Controls
import qtbase
import ec.MethodLibrary 1.0

/**
 * 统计卡片 — 对齐 MethodLibrary.tsx
 * flex items-center justify-between, p-4, icon w-12 h-12 靠右
 */
Rectangle {
    id: root

    property string label: ""
    property string value: "0"
    property string iconName: "flaskConical"
    property color iconBgColor: "#1A206DB1"
    property color iconColor: Theme.inesaPrimaryBlue
    property bool useStarIcon: false
    property bool clickable: false

    signal clicked()

    radius: 8
    color: "#FFFFFF"
    border.width: 1
    border.color: "#E8E8E8"
    implicitHeight: 80

    Column {
        id: textCol
        anchors.left: parent.left
        anchors.leftMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Label {
            text: root.label
            font.pixelSize: 12
            color: "#86909C"
        }

        Label {
            text: root.value
            font.pixelSize: 24
            font.weight: Font.Medium
            color: "#1D2129"
        }
    }

    Rectangle {
        id: iconBox
        width: 48
        height: 48
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        radius: 8
        color: root.iconBgColor

        SVG {
            visible: !root.useStarIcon
            anchors.centerIn: parent
            width: 24
            height: 24
            iconName: root.iconName
            iconColor: root.iconColor
            strokeWidth: 1.5
        }

        MlStarIcon {
            visible: root.useStarIcon
            anchors.centerIn: parent
            filled: true
            size: 24
            color: root.iconColor
        }
    }

    MouseArea {
        id: cardMouse
        anchors.fill: parent
        hoverEnabled: root.clickable
        cursorShape: root.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        enabled: root.clickable
        onClicked: root.clicked()
    }

    states: [
        State {
            name: "hovered"
            when: root.clickable && cardMouse.containsMouse
            PropertyChanges { target: root; border.color: "#80FF7D00" }
        }
    ]
}
