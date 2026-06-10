import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

Rectangle {
    id: root

    property string text: ""

    radius: 8
    color: "#1A36CFC9"
    border.width: 1
    border.color: "#4D36CFC9"
    implicitWidth: tipRow.implicitWidth + 24
    implicitHeight: tipRow.implicitHeight + 24

    RowLayout {
        id: tipRow
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        SVG {
            Layout.alignment: Qt.AlignTop
            Layout.topMargin: 2
            width: 16
            height: 16
            iconName: "info"
            iconColor: "#36CFC9"
            strokeWidth: 1.5
        }

        Label {
            Layout.fillWidth: true
            text: root.text
            wrapMode: Text.WordWrap
            font.pixelSize: 12
            color: "#36CFC9"
        }
    }
}
