import QtQuick 2.15
import QtQuick.Controls 2.15
import "." as Local

// Figma: ConfirmDialog（同目录 Dialog.qml）
Item {
    id: root
    width: 400
    height: 280

    Local.Dialog {
        id: dlg
        anchors.fill: parent
        title: qsTr("确认")
        message: qsTr("确定要执行此操作吗？该操作不可撤销。")
        primaryButtonText: qsTr("确定")
        secondaryButtonText: qsTr("取消")
    }

    Button {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        text: qsTr("打开确认框")
        onClicked: dlg.show()
    }
}
