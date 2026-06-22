import QtQuick 2.15
import "../lib_dialog" as LibDialog

// Figma: ProgressBar（映射至项目内 lib_dialog/ProgressBar；避免与 Qt.Controls.ProgressBar 同名冲突）
Item {
    id: root
    width: 400
    height: 60
    LibDialog.ProgressBar {
        id: bar
        anchors.fill: parent
        value: 62
        label: qsTr("进度")
    }
}
