import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

// Figma: CategoryNav
RowLayout {
    id: root
    spacing: 6
    implicitWidth: 360
    implicitHeight: 36

    Button { text: qsTr("全部"); flat: true; font.pixelSize: 13 }
    Button { text: qsTr("运行中"); flat: true; font.pixelSize: 13 }
    Button { text: qsTr("已停止"); flat: true; font.pixelSize: 13 }
}
