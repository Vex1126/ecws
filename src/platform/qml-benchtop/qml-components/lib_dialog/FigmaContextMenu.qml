import QtQuick 2.15
import QtQuick.Controls 2.15
import "." as Local

// Figma: ContextMenu（映射至同目录 ContextMenu）
Item {
    id: root
    width: 360
    height: 200

    Rectangle {
        anchors.fill: parent
        color: "#3a3a3a"
        border.color: "#505050"
        border.width: 1
        radius: 4

        Text {
            anchors.centerIn: parent
            text: qsTr("在此区域右键")
            color: "#ffffff"
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            onClicked: {
                ctx.show(mouse.x, mouse.y, [
                    { text: qsTr("复制"), action: function () {} },
                    { text: qsTr("粘贴"), action: function () {} },
                    { text: qsTr("删除"), action: function () {} }
                ])
            }
        }
    }

    Local.ContextMenu {
        id: ctx
        width: parent.width
        height: parent.height
    }
}
