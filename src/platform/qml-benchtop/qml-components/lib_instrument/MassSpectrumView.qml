import QtQuick 2.15
import QtQuick.Controls 2.15
import "../lib_input"

// 质谱棒图：m/z 横轴、强度归一化；peaks: { mz, intensity 0~1 }
Item {
    id: root
    width: 500
    height: 300
    property string title: "质谱"
    property var peaks: [
        { mz: 100, intensity: 0.3 },
        { mz: 150, intensity: 0.9 },
        { mz: 200, intensity: 0.5 },
        { mz: 300, intensity: 0.2 }
    ]
    property real mzMin: 50
    property real mzMax: 400
    property string xAxisLabel: "m/z"
    property string yAxisLabel: "相对强度"
    property color backgroundColor: "#2a2a2a"
    property color lineColor: "#206DB1"
    property color gridColor: "#3a3a3a"
    property color textColor: "#ffffff"
    property real _mx: -1
    property real cursorMz: 0
    property real cursorI: 0
    signal peakHover(real mz, real intensity)

    Card {
        anchors.fill: parent
        title: root.title
        backgroundColor: root.backgroundColor
        Column {
            width: parent.width
            spacing: 4
            Text {
                text: "游标 m/z=" + root.cursorMz.toFixed(1) + "  I=" + root.cursorI.toFixed(2)
                color: root.textColor
                font.pixelSize: 11
            }
            Item {
                width: parent.width
                height: 200
                Canvas {
                    id: cvs
                    anchors.fill: parent
                    onPaint: {
                        var ctx = getContext("2d")
                        var w = cvs.width
                        var h = cvs.height
                        var ph = h - 18
                        ctx.clearRect(0, 0, w, h)
                        ctx.strokeStyle = root.gridColor
                        ctx.lineWidth = 0.5
                        for (var g = 0; g <= 5; g++) {
                            var gy = (ph / 5) * g
                            ctx.beginPath()
                            ctx.moveTo(0, gy)
                            ctx.lineTo(w, gy)
                            ctx.stroke()
                        }
                        var i, p, x0, y0, hbar
                        var m0 = root.mzMin, m1 = root.mzMax
                        for (i = 0; i < root.peaks.length; i++) {
                            p = root.peaks[i]
                            x0 = (p.mz - m0) / (m1 - m0) * w
                            hbar = p.intensity * ph
                            ctx.fillStyle = root.lineColor
                            ctx.fillRect(x0 - 1.5, ph - hbar, 3, hbar)
                        }
                        if (root._mx >= 0) {
                            ctx.strokeStyle = "#ffcc00"
                            ctx.setLineDash([2, 2])
                            ctx.beginPath()
                            ctx.moveTo(root._mx, 0)
                            ctx.lineTo(root._mx, ph)
                            ctx.stroke()
                            ctx.setLineDash([])
                        }
                        ctx.fillStyle = root.textColor
                        ctx.font = "10px sans-serif"
                        ctx.fillText(root.xAxisLabel, w / 2 - 20, h - 4)
                        ctx.fillText(root.yAxisLabel, 2, 10)
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onPositionChanged: function (mouse) {
                        root._mx = mouse.x
                        var m0 = root.mzMin, m1 = root.mzMax
                        root.cursorMz = m0 + (mouse.x / cvs.width) * (m1 - m0)
                        var best = 0, j, q, d, dm = 1e9
                        for (j = 0; j < root.peaks.length; j++) {
                            q = root.peaks[j]
                            d = Math.abs(q.mz - root.cursorMz)
                            if (d < dm) { dm = d; best = q.intensity }
                        }
                        root.cursorI = best
                        root.peakHover(root.cursorMz, best)
                        cvs.requestPaint()
                    }
                    onExited: { root._mx = -1; cvs.requestPaint() }
                }
            }
        }
    }
}
