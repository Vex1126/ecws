import QtQuick
import QtQuick.Controls
import qtbase
import ec.EIS 1.0

RowLayout {
    id: footerRoot

    property string cancelText: qsTr("取消")
    property string primaryText: ""
    property bool primaryVisible: primaryText.length > 0
    property bool primaryEnabled: true

    signal cancelClicked()
    signal primaryClicked()

    Layout.fillWidth: true
    Layout.leftMargin: 24
    Layout.rightMargin: 24
    Layout.topMargin: 16
    Layout.bottomMargin: 16
    spacing: 12

    Item { Layout.fillWidth: true }

    Rectangle {
        Layout.preferredHeight: 36
        Layout.preferredWidth: cancelLabel.implicitWidth + 48
        radius: EisDialogTheme.dialogRadius
        color: cancelMouse.containsMouse ? "#80F5F5F5" : EisDialogTheme.dialogBg
        border.width: 1
        border.color: EisDialogTheme.borderColor

        Label {
            id: cancelLabel
            anchors.centerIn: parent
            text: footerRoot.cancelText
            font.pixelSize: 14
            color: EisDialogTheme.fgColor
        }

        MouseArea {
            id: cancelMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: footerRoot.cancelClicked()
        }
    }

    Rectangle {
        visible: footerRoot.primaryVisible
        enabled: footerRoot.primaryEnabled
        opacity: enabled ? 1 : 0.5
        Layout.preferredHeight: 36
        Layout.preferredWidth: primaryLabel.implicitWidth + 48
        radius: EisDialogTheme.dialogRadius
        color: primaryMouse.containsMouse ? Theme.inesaPrimaryBlue : Theme.inesaPrimaryBlue

        Label {
            id: primaryLabel
            anchors.centerIn: parent
            text: footerRoot.primaryText
            font.pixelSize: 14
            color: "#FFFFFF"
        }

        MouseArea {
            id: primaryMouse
            anchors.fill: parent
            hoverEnabled: footerRoot.primaryEnabled
            cursorShape: footerRoot.primaryEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: {
                if (footerRoot.primaryEnabled)
                    footerRoot.primaryClicked()
            }
        }
    }
}
