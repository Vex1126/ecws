import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

ColumnLayout {
    id: root

    property string label: ""
    property var model: []
    property int currentIndex: 0
    property int controlHeight: 40
    property bool required: false
    property string textRole: ""

    signal activated(int index)

    spacing: 6

    RowLayout {
        spacing: 0

        Text {
            text: root.label
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.textPrimary
        }
        Text {
            text: " *"
            font.pixelSize: Theme.fontSizeSmall
            color: "#E53935"
            visible: root.required
        }
    }

    CustomComboBox {
        Layout.fillWidth: true
        Layout.preferredHeight: root.controlHeight
        height: root.controlHeight
        implicitHeight: root.controlHeight
        model: root.model
        textRole: root.textRole
        currentIndex: root.currentIndex
        onActivated: function(index) {
            root.currentIndex = index
            root.activated(index)
        }
    }
}
