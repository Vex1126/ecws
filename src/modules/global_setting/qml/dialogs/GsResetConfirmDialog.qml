import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.GlobalSetting 1.0

Popup {
    id: root

    signal confirmed()
    signal cancelled()

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 0

    width: Math.min(420, (parent ? parent.width : 420) - 40)
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - implicitHeight) / 2) : 0

    Overlay.modal: Rectangle { color: GsDialogTheme.overlayDim }

    background: Rectangle {
        radius: GsDialogTheme.dialogRadius
        color: GsDialogTheme.dialogBg
        border.width: 1
        border.color: GsDialogTheme.borderColor
    }

    contentItem: ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 20

        Label {
            Layout.fillWidth: true
            text: qsTr("确定要恢复默认设置吗？")
            font.pixelSize: 16
            font.weight: Font.Medium
            color: GsDialogTheme.fgColor
            wrapMode: Text.WordWrap
        }

        GsDialogFooter {
            onCancelClicked: {
                root.cancelled()
                root.close()
            }
            onPrimaryClicked: {
                root.confirmed()
                root.close()
            }
        }
    }
}
