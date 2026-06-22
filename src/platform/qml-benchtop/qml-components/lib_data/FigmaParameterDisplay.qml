import QtQuick 2.15
import "."

// Figma: ParameterDisplay（映射至同目录 DigitalMeter）
DigitalMeter {
    id: root
    label: qsTr("质量数 m/z")
    value: 304.1
    unit: "Da"
    minimum: 0
    maximum: 2000
}
