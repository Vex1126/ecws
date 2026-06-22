import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

// 侧拉抽屉 + 主内容；默认子项画在 drawer 内
Item {
    id: root
    width: 400
    height: 300
    property color surfaceColor: "#2a2a2a"
    property color borderColor: "#3a3a3a"
    default property alias drawerContent: bodyCol.children
    property alias drawerOpen: drawer.opened

    function open() { drawer.open() }
    function close() { drawer.close() }
    function toggle() { if (drawer.opened) drawer.close(); else drawer.open() }

    Drawer {
        id: drawer
        width: Math.min(320, parent.width * 0.38)
        height: parent.height
        edge: Qt.LeftEdge
        background: Rectangle {
            color: root.surfaceColor
            border.color: root.borderColor
            border.width: 0
        }
        ColumnLayout {
            id: bodyCol
            width: parent.width
            spacing: 8
        }
    }
}
