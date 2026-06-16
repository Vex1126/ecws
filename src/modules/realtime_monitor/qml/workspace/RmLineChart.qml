import QtQuick
import QtQuick.Controls
import Ms.RealtimeMonitor 1.0

Item {
    id: root

    property var dataPoints: []
    property bool showGrid: true
    property bool darkBg: false
    property int fontSize: 11

    readonly property color gridColor: darkBg ? "#30363d" : "#E5E7EB"
    readonly property color axisColor: darkBg ? "#30363d" : "#DDDDDD"
    readonly property color tickColor: darkBg ? "#8B949E" : "#6B7280"

    Canvas {
        id: canvas
        anchors.fill: parent
        antialiasing: true

        onPaint: {
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)

            var pts = root.dataPoints || []
            if (!pts.length)
                return

            var padL = 48
            var padR = 16
            var padT = 16
            var padB = 36
            var w = width - padL - padR
            var h = height - padT - padB
            if (w <= 0 || h <= 0)
                return

            var minX = pts[0].t
            var maxX = pts[0].t
            var minY = pts[0].current
            var maxY = pts[0].current
            for (var i = 0; i < pts.length; ++i) {
                minX = Math.min(minX, pts[i].t)
                maxX = Math.max(maxX, pts[i].t)
                minY = Math.min(minY, pts[i].current, pts[i].voltage)
                maxY = Math.max(maxY, pts[i].current, pts[i].voltage)
            }
            if (minX === maxX) maxX = minX + 1
            if (minY === maxY) { minY -= 1; maxY += 1 }

            function xPx(x) { return padL + (x - minX) / (maxX - minX) * w }
            function yPx(y) { return padT + (1 - (y - minY) / (maxY - minY)) * h }

            if (root.showGrid) {
                ctx.strokeStyle = root.gridColor
                ctx.lineWidth = 1
                ctx.setLineDash([3, 3])
                for (var gx = 0; gx <= 10; ++gx) {
                    var x = padL + gx / 10 * w
                    ctx.beginPath()
                    ctx.moveTo(x, padT)
                    ctx.lineTo(x, padT + h)
                    ctx.stroke()
                }
                for (var gy = 0; gy <= 8; ++gy) {
                    var y = padT + gy / 8 * h
                    ctx.beginPath()
                    ctx.moveTo(padL, y)
                    ctx.lineTo(padL + w, y)
                    ctx.stroke()
                }
                ctx.setLineDash([])
            }

            ctx.strokeStyle = root.axisColor
            ctx.lineWidth = 1
            ctx.strokeRect(padL, padT, w, h)

            ctx.fillStyle = root.tickColor
            ctx.font = String(root.fontSize) + "px sans-serif"
            ctx.fillText("t", padL + w - 8, padT + h + 24)

            function drawSeries(key, color) {
                ctx.strokeStyle = color
                ctx.lineWidth = 1.5
                ctx.beginPath()
                for (var p = 0; p < pts.length; ++p) {
                    var px = xPx(pts[p].t)
                    var py = yPx(pts[p][key])
                    if (p === 0) ctx.moveTo(px, py)
                    else ctx.lineTo(px, py)
                }
                ctx.stroke()
            }

            drawSeries("current", "#165DFF")
            drawSeries("voltage", "#36CFC9")
        }
    }

    onDataPointsChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()
    onShowGridChanged: canvas.requestPaint()
    onDarkBgChanged: canvas.requestPaint()
    onFontSizeChanged: canvas.requestPaint()
}
