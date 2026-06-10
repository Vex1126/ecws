import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

Popup {
    id: root
    signal confirmed(string name)
    property string channelLabel: "1"
    property string defaultName: ""

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 0
    width: Math.min(420, (parent ? parent.width : 420) - 40)
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - implicitHeight) / 2) : 0

    onOpened: nameField.text = root.defaultName

    Overlay.modal: Rectangle { color: "#59000000" }
    background: Rectangle {
        radius: 8
        color: "#FFFFFF"
        border.width: 1
        border.color: "#E8E8E8"
    }

    contentItem: ColumnLayout {
        spacing: 0
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 24
            Label {
                Layout.fillWidth: true
                text: qsTr("创建新序列")
                font.pixelSize: 18
                font.weight: Font.Medium
                color: "#1D2129"
            }
            Rectangle {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                radius: 8
                color: closeMouse.containsMouse ? "#F5F5F5" : "transparent"
                SVG { anchors.centerIn: parent; width: 20; height: 20; iconName: "close"; iconColor: "#86909C" }
                MouseArea {
                    id: closeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.close()
                }
            }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: "#E8E8E8" }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.margins: 24
            spacing: 8
            Label { text: qsTr("序列名称"); font.pixelSize: 14; color: "#1D2129" }
            TextField {
                id: nameField
                Layout.fillWidth: true
                placeholderText: qsTr("请输入序列名称")
                font.pixelSize: 14
                padding: 12
                background: Rectangle { radius: 8; border.width: 1; border.color: "#E8E8E8"; color: "#FFFFFF" }
                onAccepted: {
                    root.confirmed(text.trim())
                    root.close()
                }
            }
            Label {
                text: qsTr("在通道 %1 上创建新的实验序列").arg(root.channelLabel)
                font.pixelSize: 12
                color: "#86909C"
            }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: "#E8E8E8" }
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 24
            spacing: 12
            Item { Layout.fillWidth: true }
            Rectangle {
                Layout.preferredWidth: 96
                Layout.preferredHeight: 36
                radius: 8
                color: cancelMouse.containsMouse ? "#F5F5F5" : "#FFFFFF"
                border.width: 1
                border.color: "#E8E8E8"
                Label { anchors.centerIn: parent; text: qsTr("取消"); font.pixelSize: 14; color: "#1D2129" }
                MouseArea { id: cancelMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.close() }
            }
            Rectangle {
                Layout.preferredWidth: 96
                Layout.preferredHeight: 36
                radius: 8
                color: okMouse.containsMouse ? "#1A5A93" : Theme.inesaPrimaryBlue
                Label { anchors.centerIn: parent; text: qsTr("创建"); font.pixelSize: 14; color: "#FFFFFF" }
                MouseArea {
                    id: okMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: { root.confirmed(nameField.text.trim()); root.close() }
                }
            }
        }
    }
}
