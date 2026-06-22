import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

// Figma: StatusIndicator
RowLayout {
    id: root
    spacing: 12
    implicitWidth: 200
    implicitHeight: 32

    property color okColor: "#28A745"
    property color warnColor: "#FFC107"
    property color errColor: "#DC3545"

    Row {
        spacing: 4
        Rectangle { width: 10; height: 10; radius: 5; color: root.okColor }
        Text { text: qsTr("正常"); color: "#e0e0e0"; font.pixelSize: 12; verticalAlignment: Text.AlignVCenter }
    }
    Row {
        spacing: 4
        Rectangle { width: 10; height: 10; radius: 5; color: root.warnColor }
        Text { text: qsTr("警告"); color: "#e0e0e0"; font.pixelSize: 12; verticalAlignment: Text.AlignVCenter }
    }
    Row {
        spacing: 4
        Rectangle { width: 10; height: 10; radius: 5; color: root.errColor }
        Text { text: qsTr("故障"); color: "#e0e0e0"; font.pixelSize: 12; verticalAlignment: Text.AlignVCenter }
    }
}
