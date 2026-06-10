import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

Rectangle {
    id: root

    property string title: ""
    property string subtitle: ""
    property bool selected: false
    property bool thickBorder: false
    property int titleSize: 14

    signal clicked()

    radius: 8
    border.width: thickBorder ? 2 : 1
    border.color: selected
                    ? Theme.inesaPrimaryBlue
                    : (tileMouse.containsMouse ? "#80206DB1" : "#E8E8E8")
    color: selected ? "#1A206DB1" : (tileMouse.containsMouse ? "#0D206DB1" : "#33F5F5F5")

    implicitHeight: contentColumn.implicitHeight + (thickBorder ? 32 : 24)
    implicitWidth: 120

    ColumnLayout {
        id: contentColumn
        anchors.fill: parent
        anchors.margins: thickBorder ? 16 : 12
        spacing: thickBorder ? 8 : 0

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Label {
                Layout.fillWidth: true
                text: root.title
                font.pixelSize: root.titleSize
                font.weight: thickBorder && root.titleSize >= 20 ? Font.DemiBold : Font.Medium
                color: "#1D2129"
                wrapMode: Text.WordWrap
            }

            SVG {
                visible: root.selected
                width: thickBorder ? 20 : 16
                height: thickBorder ? 20 : 16
                iconName: "check"
                iconColor: Theme.inesaPrimaryBlue
                strokeWidth: 2
            }
        }

        Label {
            Layout.fillWidth: true
            visible: root.subtitle.length > 0
            text: root.subtitle
            font.pixelSize: 12
            color: "#86909C"
            wrapMode: Text.WordWrap
        }
    }

    MouseArea {
        id: tileMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
