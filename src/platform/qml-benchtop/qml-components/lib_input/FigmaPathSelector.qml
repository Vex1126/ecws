import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

// Figma: PathSelector
RowLayout {
    id: root
    spacing: 8
    implicitWidth: 320
    implicitHeight: 36

    TextField {
        id: pathField
        Layout.fillWidth: true
        placeholderText: qsTr("文件或目录路径")
        readOnly: true
        text: "C:/Data/example"
        font.pixelSize: 13
    }
    Button {
        text: qsTr("浏览")
        onClicked: {
            // 演示：实际工程可接 Native 文件对话框
            pathField.text = "C:/Data/selected"
        }
    }
}
