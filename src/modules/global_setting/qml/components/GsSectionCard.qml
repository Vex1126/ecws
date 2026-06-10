import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

Rectangle {
    id: root

    property string iconName: "settings"
    property string title: ""
    property string subtitle: ""
    property int columnSpan: 1
    default property alias content: contentSlot.data

    radius: 8
    color: "#FFFFFF"
    border.width: 1
    border.color: "#E8E8E8"
    implicitWidth: 320
    implicitHeight: cardColumn.implicitHeight + 40

    ColumnLayout {
        id: cardColumn
        anchors.fill: parent
        anchors.margins: 20
        spacing: 12

        RowLayout {
            id: headerRow
            Layout.fillWidth: true
            Layout.bottomMargin: 4
            spacing: 12

            Rectangle {
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                radius: 8
                color: "#1A206DB1"

                SVG {
                    anchors.centerIn: parent
                    width: 20
                    height: 20
                    iconName: root.iconName
                    iconColor: Theme.inesaPrimaryBlue
                    strokeWidth: 1.5
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Label {
                    text: root.title
                    font.pixelSize: 16
                    font.weight: Font.Medium
                    color: "#1D2129"
                }

                Label {
                    text: root.subtitle
                    font.pixelSize: 12
                    color: "#86909C"
                }
            }
        }

        Item {
            id: contentSlot
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignTop
            implicitHeight: childrenRect.height
        }
    }
}
