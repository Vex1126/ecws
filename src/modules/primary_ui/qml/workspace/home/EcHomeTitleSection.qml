import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.PrimaryUI 1.0

Item {
    id: root
    implicitHeight: titleColumn.implicitHeight

    Column {
        id: titleColumn
        spacing: 4

        Label {
            text: qsTr("工作台概览")
            font.pixelSize: 18
            font.weight: Font.Medium
            color: Theme.textPrimary
        }

        Label {
            text: qsTr("电化学工作站控制与管理中心")
            font.pixelSize: 14
            color: Theme.textSecondary
        }
    }
}

