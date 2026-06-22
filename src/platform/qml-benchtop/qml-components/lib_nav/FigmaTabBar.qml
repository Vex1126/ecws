import QtQuick 2.15
import QtQuick.Controls 2.15

// Figma: TabBar
TabBar {
    id: root
    width: 320
    TabButton { text: qsTr("参数") }
    TabButton { text: qsTr("结果") }
    TabButton { text: qsTr("日志") }
}
