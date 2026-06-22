import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

// Figma: MenuBar（窗口内可替换为原生 MenuBar；此处为典型布局示意）
RowLayout {
    id: root
    spacing: 0
    implicitWidth: 400
    implicitHeight: 32

    ToolButton { text: qsTr("文件"); font.pixelSize: 12 }
    ToolButton { text: qsTr("编辑"); font.pixelSize: 12 }
    ToolButton { text: qsTr("视图"); font.pixelSize: 12 }
    ToolButton { text: qsTr("帮助"); font.pixelSize: 12 }
    Item { Layout.fillWidth: true }
}
