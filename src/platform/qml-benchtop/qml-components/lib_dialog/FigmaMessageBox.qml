import QtQuick 2.15
import QtQuick.Controls 2.15
import "." as Local

// Figma: MessageBox（映射至 AppMessageBox）
Item {
    id: root
    width: 400
    height: 200

    Button {
        id: openBtn
        anchors.centerIn: parent
        text: qsTr("打开 MessageBox")
        onClicked: box.open()
    }

    Local.AppMessageBox {
        id: box
        x: (parent.width - width) / 2
        y: (parent.height - height) / 2
        parent: root
        title: qsTr("消息")
        message: qsTr("这是 AppMessageBox 的示例。")
        standardButtons: 2
    }
}
