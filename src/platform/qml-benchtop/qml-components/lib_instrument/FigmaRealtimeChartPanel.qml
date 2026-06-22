import QtQuick 2.15
import "."

// Figma: RealtimeChartPanel（映射至同目录 RealTimeChart）
Item {
    id: root
    width: 520
    height: 280

    RealTimeChart {
        anchors.fill: parent
        title: qsTr("实时曲线 (Figma)")
    }
}
