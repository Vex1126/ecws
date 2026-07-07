import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.PrimaryUI 1.0

Item {
    id: root

    property string title: ""
    property color accentColor: Theme.inesaPrimaryBlue
    property var cards: []
    property int columns: 2
    property int cardHeight: 120

    signal cardTriggered(string actionId)

    implicitHeight: groupColumn.implicitHeight

    ColumnLayout {
        id: groupColumn
        anchors.fill: parent
        spacing: 16

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                Layout.preferredWidth: 4
                Layout.preferredHeight: 20
                radius: 2
                color: root.accentColor
            }

            Label {
                Layout.fillWidth: true
                text: root.title
                font.pixelSize: 14
                font.weight: Font.Medium
                color: Theme.textPrimary
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: root.columns
            columnSpacing: 12
            rowSpacing: 12

            Repeater {
                model: root.cards
                delegate: EcHomeModuleCard {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.cardHeight
                    title: modelData.title
                    subtitle: modelData.subtitle
                    iconName: modelData.icon
                    backgroundColor: modelData.color
                    onTriggered: root.cardTriggered(modelData.actionId)
                }
            }
        }
    }
}

