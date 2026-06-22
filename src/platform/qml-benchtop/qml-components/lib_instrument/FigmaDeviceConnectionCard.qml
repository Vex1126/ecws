import QtQuick 2.15
import QtQuick.Layouts 1.15
import "../lib_input"
import "../lib_nav"

// Figma: DeviceConnectionCard
Item {
    id: root
    width: 400
    height: 120

    Card {
        anchors.fill: parent
        title: qsTr("设备连接")
        ColumnLayout {
            width: parent.width
            spacing: 8
            ConnectionStatusBar {
                Layout.fillWidth: true
                state: "connected"
                detail: qsTr("序列号 MS-2026-001")
            }
        }
    }
}
