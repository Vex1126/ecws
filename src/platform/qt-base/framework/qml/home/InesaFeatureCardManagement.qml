import QtQuick
import QtQuick.Controls
import qtbase
import QmlBenchtop 1.0

/**
 * 管理区弱色卡片：灰蓝 #5C7A99，48px 图标，高度 110，阴影更轻。
 */
Item {
    id: root
    implicitWidth: 180
    implicitHeight: 100

    property string iconName: "slidersH"
    property string label: ""

    signal triggered()

    Rectangle {
        z: -2
        anchors.centerIn: parent
        width: parent.width
        height: parent.height
        color: "#1A000000"
        radius: Theme.radiusLarge
        y: 3
    }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: Theme.radiusLarge
        color: mArea.containsMouse && !mArea.pressed ? "#6A8AAA" : Theme.inesaManagementBlue
        border.width: 1
        border.color: "#28FFFFFF"

        Row {
            anchors.centerIn: parent
            spacing: Theme.spacingM
            width: parent.width - Theme.spacingM * 2
            leftPadding: Theme.spacingXS
            rightPadding: Theme.spacingXS

            SVG {
                width: 40
                height: 40
                iconName: root.iconName
                iconColor: "#ffffff"
            }
            Label {
                width: Math.max(0, parent.width - 40 - parent.spacing)
                text: root.label
                font.pixelSize: Theme.fontSizeSmall
                font.bold: true
                lineHeight: 1.1
                color: "#F5F8FB"
                elide: Text.ElideRight
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                verticalAlignment: Text.AlignVCenter
            }
        }

        MouseArea {
            id: mArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.triggered()
        }
    }
}
