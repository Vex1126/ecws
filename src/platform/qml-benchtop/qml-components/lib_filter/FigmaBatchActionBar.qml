import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

// Figma: BatchActionBar
RowLayout {
    id: root
    spacing: 8
    implicitWidth: 360
    implicitHeight: 36

    Text { text: qsTr("已选 0 项"); color: "#9aa3b5"; font.pixelSize: 12 }
    Item { Layout.fillWidth: true; height: 1 }
    Button { text: qsTr("删除"); font.pixelSize: 12 }
    Button { text: qsTr("导出"); font.pixelSize: 12 }
    Button { text: qsTr("合并"); font.pixelSize: 12; enabled: false }
}
