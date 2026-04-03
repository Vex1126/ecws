import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Ms.ReportGeneration 1.0

/**
 * 报告生成 - 主视图
 * 风格参考 ms-qualitative：行高24px、字体10px、悬浮#f5f5f5、选中#e3f2fd
 */
Item {
    id: root
    anchors.fill: parent

    ModulePanel {
        anchors.fill: parent
        title: qsTr("报告生成")
        iconColor: "#2a7fd4"

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8

            Label {
                text: qsTr("分析报告生成与导出")
                font.pixelSize: 10
                color: "#333333"
            }
            Item { Layout.fillHeight: true }
        }
    }
}
