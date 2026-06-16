import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0
import Ms.PrimaryUI 1.0

Rectangle {
    id: root

    property string iconName: ""
    property color iconColor: "#94A3B8"
    property string labelText: ""
    property color labelColor: "#0F172A"
    property bool labelBold: false
    property color hoverColor: "#F8FAFC"
    property color normalColor: "#FFFFFF"

    signal triggered()

    implicitHeight: 50
    color: rowMouse.containsMouse ? hoverColor : normalColor

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 12

        Item {
            Layout.preferredWidth: 16
            Layout.preferredHeight: 16
            Layout.alignment: Qt.AlignVCenter

            SVG {
                anchors.centerIn: parent
                width: 16
                height: 16
                iconName: root.iconName
                iconColor: root.iconColor
            }
        }

        Label {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            text: root.labelText
            color: root.labelColor
            font.pixelSize: 14
            font.weight: root.labelBold ? Font.Medium : Font.Normal
        }
    }

    MouseArea {
        id: rowMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.triggered()
    }
}
