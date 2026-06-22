import QtQuick 2.15
import QtQuick.Controls 2.15
import "." as Local

// Figma: Tooltip（映射至 ThemedInfoTip）
Item {
    id: root
    width: 120
    height: 40

    Local.ThemedInfoTip {
        anchors.centerIn: parent
        tip: qsTr("这是工具提示内容，悬停「?」即可查看。")
    }
}
