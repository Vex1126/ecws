import QtQuick 2.15
import QtQuick.Controls 2.15
import "../lib_input" as In

// Figma: FormGroup（自定义 GroupBox 需命名空间，避免与 Qt.Controls.GroupBox 冲突）
Item {
    id: root
    width: 400
    height: 220

    In.GroupBox {
        anchors.fill: parent
        title: qsTr("进样参数")
        TextField { width: parent.width; text: "10"; placeholderText: "体积 µL" }
    }
}
