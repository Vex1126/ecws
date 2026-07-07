import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.ECGraph 1.0

/**
 * 图形模块：显示 CV / Tafel / LSV 等曲线的主图区域（先用简易 Canvas 折线图跑通 UI）。
 */
Item {
    id: root
    anchors.fill: parent

    // 外部可传入数据：建议与 SimpleLineChart.series 结构一致
    property var series: []

    ModulePanel {
        anchors.fill: parent
        title: qsTr("图形")
        iconColor: "#2a7fd4"

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8

            // 主图
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 6
                color: "#ffffff"
                border.color: "#ddd"
                border.width: 1

                SimpleLineChart {
                    anchors.fill: parent
                    anchors.margins: 6
                    series: root.series
                }
            }
        }
    }
}

