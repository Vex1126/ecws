import QtQuick
import QtQuick.Controls
import qtbase
import QmlBenchtop 1.0

/**
 * 采集/处理区主色卡片：#206DB1，64px 图标，较强阴影，hover 提亮。
 * 由 InesaHomeContent 使用，点击时发出根级 onPrimaryCardClicked 信号（由父级转发）。
 */
Item {
    id: root
    implicitWidth: 160
    implicitHeight: 128

    property string iconName: "batch"
    property string label: ""

    signal triggered()

    // 轻阴影，避免过重「盒子」感
    Rectangle {
        z: -2
        anchors.centerIn: parent
        width: parent.width
        height: parent.height
        color: "#22000000"
        radius: Theme.radiusLarge
        y: 4
    }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: Theme.radiusLarge
        color: pArea.containsMouse && !pArea.pressed
               ? Theme.inesaCardHover
               : Theme.inesaPrimaryBlue
        border.width: 1
        border.color: "#30FFFFFF"
        antialiasing: true

        Column {
            anchors.centerIn: parent
            spacing: Theme.spacingS
            width: parent.width - Theme.spacingM * 2

            SVG {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 56
                height: 56
                iconName: root.iconName
                iconColor: "#ffffff"
            }

            Label {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.label
                font.pixelSize: Theme.fontSizeSmall
                font.bold: true
                lineHeight: 1.15
                color: "#F8FCFF"
                elide: Text.ElideRight
                wrapMode: Text.WordWrap
                maximumLineCount: 2
            }
        }

        MouseArea {
            id: pArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.triggered()
        }
    }
}
