import QtQuick 2.15
import QtQuick.Controls 2.15
import "." as Local

// Figma: Dialog（映射至同目录 Dialog.qml；勿用 Qt.Controls.Dialog）
Item {
    id: root
    width: 400
    height: 280

    Local.Dialog {
        id: dlg
        anchors.fill: parent
        title: qsTr("通用对话框")
        message: qsTr("这是 Figma 规范中的通用对话框示例。")
        primaryButtonText: qsTr("确定")
        secondaryButtonText: qsTr("取消")
    }

    Button {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        text: qsTr("打开 Dialog")
        onClicked: dlg.show()
    }
}
