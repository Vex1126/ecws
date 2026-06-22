import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

ColumnLayout {
    id: root

    // Expose TextField "accepted" (Return/Enter key) to parent users.
    signal accepted()

    property string label: ""
    property string text: ""
    property string hint: ""
    property string placeholderText: ""
    property bool bold: false
    property color labelColor: Theme.textPrimary
    property bool required: false
    property bool readOnly: false
    property int echoMode: TextInput.Normal

    spacing: 6

    RowLayout {
        spacing: 0

        Text {
            text: root.label
            font.pixelSize: Theme.fontSizeSmall
            color: root.labelColor
            font.bold: root.bold
        }
        Text {
            text: " *"
            font.pixelSize: Theme.fontSizeSmall
            font.bold: root.bold
            color: "#E53935"
            visible: root.required
        }
    }

    FigmaTextField {
        Layout.fillWidth: true
        Layout.preferredHeight: 36
        verticalAlignment: Text.AlignVCenter
        text: root.text
        placeholderText: root.placeholderText
        echoMode: root.echoMode
        readOnly: root.readOnly
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.inputTextColor
        placeholderTextColor: Theme.inputPlaceholderTextColor
        selectionColor: Theme.primaryColor
        selectedTextColor: "#ffffff"
        onTextChanged: root.text = text

        background: Rectangle {
            color: Theme.surfaceColor
            border.color: "#c0c0c0"
            border.width: 1
            radius: Theme.radiusSmall
        }

        // Forward Return/Enter pressed to the outside.
        onAccepted: root.accepted()
    }

    Text {
        visible: root.hint !== ""
        text: root.hint
        font.pixelSize: Theme.fontSizeHint
        color: Theme.textDisabled
    }
}
