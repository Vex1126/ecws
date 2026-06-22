import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

// Figma: FormLayout（双列标签+输入示意）
Item {
    id: root
    width: 420
    height: 140

    GridLayout {
        id: g
        anchors.fill: parent
        columns: 2
        columnSpacing: 16
        rowSpacing: 8

        Label { text: qsTr("名称") }
        TextField { text: "Sample-01" }
        Label { text: qsTr("方法") }
        TextField { text: "MRM" }
    }
}
