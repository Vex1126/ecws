import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.MethodLibrary 1.0

Rectangle {
    id: root

    Layout.fillWidth: true
    radius: MlDialogTheme.dialogRadius
    color: MlDialogTheme.dialogBg
    border.width: 1
    border.color: MlDialogTheme.borderColor
    implicitHeight: rowBody.implicitHeight + 32

    property string label: ""
    property string subLabel: ""
    property var options: []
    property string value: "auto"
    property string autoFreq: ""
    property bool readOnly: false

    function indexForValue(v) {
        for (var i = 0; i < options.length; ++i) {
            if (String(options[i].value) === String(v))
                return i
        }
        return 0
    }

    ColumnLayout {
        id: rowBody
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Label {
                text: root.label
                font.pixelSize: 14
                font.weight: Font.Medium
                color: MlDialogTheme.fgColor
            }

            Label {
                text: root.subLabel
                font.pixelSize: 12
                color: MlDialogTheme.mutedColor
            }
        }

        ComboBox {
            id: optionCombo
            Layout.fillWidth: true
            enabled: !root.readOnly
            model: root.options.map(function (entry) { return entry.label })
            font.pixelSize: 14
            implicitHeight: 40
            currentIndex: root.indexForValue(root.value)

            background: Rectangle {
                radius: MlDialogTheme.dialogRadius
                border.width: 1
                border.color: optionCombo.activeFocus ? MlDialogTheme.primaryColor : MlDialogTheme.borderColor
                color: root.readOnly ? MlDialogTheme.readOnlyFieldBg : MlDialogTheme.dialogBg
            }

            onActivated: function(index) {
                if (index < 0 || index >= root.options.length)
                    return
                var next = String(root.options[index].value)
                if (next === root.value)
                    return
                root.value = next
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: root.value === "auto"
            spacing: 12

            Label {
                text: qsTr("自动匹配截止频率")
                font.pixelSize: 12
                color: MlDialogTheme.mutedColor
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 32
                radius: 4
                color: Qt.rgba(0, 0, 0, 0.04)
                border.width: 1
                border.color: MlDialogTheme.borderColor

                Label {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    verticalAlignment: Text.AlignVCenter
                    text: root.autoFreq
                    font.pixelSize: 13
                    color: MlDialogTheme.mutedColor
                }
            }
        }
    }
}
