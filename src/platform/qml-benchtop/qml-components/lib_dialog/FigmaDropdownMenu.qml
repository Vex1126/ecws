import QtQuick 2.15
import QtQuick.Controls 2.15

// Figma: DropdownMenu
Item {
    id: root
    width: 240
    height: 48

    Button {
        id: menuBtn
        text: qsTr("更多操作 \u25BC")
        onClicked: menu.open()
    }

    Menu {
        id: menu
        y: menuBtn.height
        x: 0
        MenuItem { text: qsTr("导出"); onTriggered: {} }
        MenuItem { text: qsTr("打印"); onTriggered: {} }
        MenuItem { text: qsTr("设置"); onTriggered: {} }
    }
}
