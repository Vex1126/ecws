import QtQuick 2.15
import "."

// Figma: InstrumentStatusPanel（映射至同目录 InstrumentStatusGrid）
InstrumentStatusGrid {
    id: root
    labels: [qsTr("真空"), qsTr("源温"), qsTr("分子泵"), qsTr("传输")]
    values: ["1.2e-5", "210", "on", "ok"]
    units: [qsTr("Torr"), "°C", "", ""]
}