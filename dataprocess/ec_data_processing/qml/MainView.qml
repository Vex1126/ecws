import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import ec.ECDataProcessing 1.0

/**
 * 电化学工作站（模块入口）：复刻图片顶部 TabBar：
 *  - 控制（左侧设备与技术、开始/停止）
 *  - 图形（CV 曲线等）
 *  - 数据处理（从曲线提取参数的结果区）
 *
 * 说明：控制/图形/数据处理分别为独立 DLL(QML module)；这里负责把三者拼起来。
 */
Item {
    id: root
    anchors.fill: parent

    // 这里先使用示例数据，把 UI 完整跑通
    property var sampleSeries: generateSampleSeries()

    function allPointsFromSeries(sers) {
        var out = []
        if (!sers)
            return out
        for (var si = 0; si < sers.length; ++si) {
            var pts = sers[si].points
            if (!pts)
                continue
            for (var pi = 0; pi < pts.length; ++pi)
                out.push(pts[pi])
        }
        return out
    }

    function generateSampleSeries() {
        var out = []
        var s1 = { name: "Forward", color: "#d32f2f", points: [] }
        var s2 = { name: "Reverse", color: "#2e7d32", points: [] }
        var n = 61
        for (var i = 0; i < n; ++i) {
            var t = i / (n - 1)
            var x = -0.10 + t * 0.60
            var ga1 = Math.exp(-Math.pow((x - 0.22) / 0.08, 2))
            var ga2 = Math.exp(-Math.pow((x - 0.32) / 0.06, 2))
            var ga3 = Math.exp(-Math.pow((x - 0.46) / 0.05, 2))
            var y1 = 0.9 * ga1 + 0.35 * ga2 - 1.0 * ga3 + 0.05 * Math.sin(10 * x)
            var y2 = 0.75 * ga1 - 0.25 * ga2 - 0.65 * ga3 + 0.03 * Math.sin(9 * x)
            s1.points.push({ x: x, y: y1 })
            s2.points.push({ x: x, y: y2 })
        }
        out.push(s1)
        out.push(s2)
        return out
    }

    // 计算峰值（示例）
    readonly property var _points: allPointsFromSeries(sampleSeries)
    readonly property double _peakY: calcPeakY(_points)
    readonly property double _peakX: calcPeakX(_points)

    function calcPeakY(pts) {
        var bestY = -1e9
        for (var i = 0; i < pts.length; ++i) {
            if (pts[i].y > bestY)
                bestY = pts[i].y
        }
        return pts.length ? bestY : 0.0
    }

    function calcPeakX(pts) {
        var bestX = 0.0
        var bestY = -1e9
        for (var i = 0; i < pts.length; ++i) {
            if (pts[i].y > bestY) {
                bestY = pts[i].y
                bestX = pts[i].x
            }
        }
        return pts.length ? bestX : 0.0
    }

    ModulePanel {
        anchors.fill: parent
        title: qsTr("电化学工作站")
        iconColor: "#2196F3"

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10
            // 数据处理（示例）
            Label {
                text: qsTr("曲线分析（示例结果）")
                font.pixelSize: 12
                font.bold: true
                color: "#333"
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: "#e0e0e0"
            }

            Label {
                text: qsTr("峰值电流 i_peak: %1 i-e6A").arg(_peakY.toFixed(3))
                font.pixelSize: 11
                color: "#2a7fd4"
            }
            Label {
                text: qsTr("峰值电位 E_peak: %1 V").arg(_peakX.toFixed(3))
                font.pixelSize: 11
                color: "#2a7fd4"
            }
            Label {
                text: qsTr("当前点数: %1").arg(_points.length)
                font.pixelSize: 11
                color: "#666"
            }

            Item { Layout.fillHeight: true }

            // TODO: 这里后续对 CV/LSV/Tafel 数据做平滑、拟合与导出。
            Label {
                text: qsTr("后续：加入平滑/拟合/导出等数据处理流程。")
                font.pixelSize: 10
                color: "#888"
                wrapMode: Text.WordWrap
            }
        }
    }
}

