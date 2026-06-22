import QtQuick 2.15
import QtQuick.Controls 2.15

// 局部遮罩 + 忙碌环；用 anchors.fill 盖住目标区域
Item {
    id: root
    width: 200
    height: 120
    property bool active: true
    property string label: "加载中…"
    property color overlayColor: "#aa0f1117"
    property color textColor: "#ffffff"

    property alias busyRunning: bus.running

    MouseArea {
        z: 4
        anchors.fill: parent
        visible: root.active
        enabled: root.active
        hoverEnabled: false
        onClicked: function (mouse) { mouse.accepted = true }
    }

    Rectangle {
        id: dim
        anchors.fill: parent
        visible: root.active
        color: root.overlayColor
        z: 1
    }

    Column {
        z: 2
        visible: root.active
        spacing: 12
        anchors.centerIn: parent

        BusyIndicator {
            id: bus
            width: 48
            height: 48
            running: root.active
        }

        Text {
            visible: root.label.length > 0
            text: root.label
            color: root.textColor
            font.pixelSize: 13
            horizontalAlignment: Text.AlignHCenter
        }
    }
}
