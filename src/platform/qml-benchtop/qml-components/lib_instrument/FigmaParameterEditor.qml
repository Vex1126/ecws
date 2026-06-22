import QtQuick 2.15
import QtQuick.Layouts 1.15
import "../lib_form"

// Figma: ParameterEditor（多参数编辑示例）
Item {
    id: root
    width: 360
    height: 200

    ColumnLayout {
        anchors.fill: parent
        spacing: 8
        UnitTextField { Layout.fillWidth: true; label: qsTr("毛细管温度"); text: "275"; unit: "°C" }
        UnitTextField { Layout.fillWidth: true; label: qsTr("喷雾气"); text: "35"; unit: "arb" }
    }
}
