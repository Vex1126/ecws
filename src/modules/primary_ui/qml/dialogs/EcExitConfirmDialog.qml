import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

Popup {
    id: root

    property string titleText: qsTr("退出确认")
    property string messageText: qsTr("确定要全部退出吗？")
    property string confirmText: qsTr("确定")
    property string cancelText: qsTr("取消")
    property bool suppressReminderChecked: false

    signal confirmed()
    signal cancelled()

    function triggerCancel() {
        root.cancelled()
        root.close()
    }

    modal: true
    focus: true
    closePolicy: Popup.NoAutoClose
    padding: 0

    readonly property int dialogWidth: 700
    readonly property int dialogHeight: 246

    width: Math.min(dialogWidth, (parent ? parent.width : dialogWidth) - 40)
    height: dialogHeight
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - height) / 2) : 0

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        enabled: root.opened
        onActivated: root.triggerCancel()
    }

    Overlay.modal: Rectangle {
        color: "#59000000"
    }

    background: Rectangle {
        radius: 12
        color: "#F5F5F5"
        border.width: 1
        border.color: "#E2E2E2"
    }

    contentItem: Item {
        anchors.fill: parent

        Label {
            id: titleLabel
            x: 30
            y: 24
            text: root.titleText
            color: "#1D1D1F"
            font.pixelSize: 32
            font.weight: Font.Medium
        }

        Label {
            id: messageLabel
            x: 30
            y: 104
            width: root.width - 60
            text: root.messageText
            color: "#1D1D1F"
            font.pixelSize: 24
            wrapMode: Text.WordWrap
        }

        Row {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.leftMargin: 30
            anchors.bottomMargin: 22
            spacing: 10

            CheckBox {
                id: suppressReminderCheck
                anchors.verticalCenter: parent.verticalCenter
                checked: root.suppressReminderChecked
                onToggled: root.suppressReminderChecked = checked
                text: qsTr("关闭提醒")
                font.pixelSize: 20
                indicator.width: 26
                indicator.height: 26
            }
        }

        Row {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: 30
            anchors.bottomMargin: 22
            spacing: 14

            Rectangle {
                width: 160
                height: 62
                radius: 8
                color: confirmArea.pressed ? "#1B5E93" : (confirmArea.containsMouse ? "#2B6FAE" : Theme.inesaPrimaryBlue)

                Label {
                    anchors.centerIn: parent
                    text: root.confirmText
                    color: "#FFFFFF"
                    font.pixelSize: 22
                    font.weight: Font.Medium
                }

                MouseArea {
                    id: confirmArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.confirmed()
                        root.close()
                    }
                }
            }

            Rectangle {
                width: 160
                height: 62
                radius: 8
                color: cancelArea.pressed ? "#D5D5D5" : (cancelArea.containsMouse ? "#DCDCDC" : "#D0D0D0")

                Label {
                    anchors.centerIn: parent
                    text: root.cancelText
                    color: "#1E2B3A"
                    font.pixelSize: 22
                    font.weight: Font.Medium
                }

                MouseArea {
                    id: cancelArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.triggerCancel()
                }
            }
        }
    }
}
