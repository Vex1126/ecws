import QtQuick 2.15
import QtQuick.Controls 2.15
import "../lib_dialog" as LibDialog

// Figma: InfoBox（映射至 lib_dialog/InfoBar）
Item {
    id: root
    width: 400
    height: 64

    LibDialog.InfoBar {
        id: inf
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
    }

    Component.onCompleted: {
        inf.show(qsTr("这是信息框（InfoBox）的示例提示。"), "info", 0)
    }
}
