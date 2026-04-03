import QtQuick

/**
 * 简易线图：使用 Canvas 直接绘制网格与折线，避免引入 QtCharts 依赖。
 *
 * series: [
 *   { name: "xxx", color: "#ff0000", points: [ {x:0.0, y:0.1}, ... ] }
 * ]
 */
Item {
    id: root
    anchors.fill: parent

    property var series: []

    readonly property var _sampleSeries: generateSampleSeries()

    // 当 series 为空时，使用示例数据（便于先跑通 UI）
    function effectiveSeries() {
        if (series && series.length)
            return series
        return _sampleSeries
    }

    function generateSampleSeries() {
        var out = []
        var s1 = { name: "Forward", color: "#d32f2f", points: [] }
        var s2 = { name: "Reverse", color: "#2e7d32", points: [] }
        // Potential: [-0.10, 0.50]，Current: 通过若干“峰”形状模拟（近似 CV 曲线）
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

    Canvas {
        id: canvas
        anchors.fill: parent
        antialiasing: true
        contextType: "2d"

        onPaint: {
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)

            var sers = root.effectiveSeries()
            if (!sers || !sers.length)
                return

            // 采集全部点用于标定坐标系
            var all = []
            for (var si = 0; si < sers.length; ++si) {
                var pts = sers[si].points
                if (!pts || !pts.length)
                    continue
                for (var pi = 0; pi < pts.length; ++pi)
                    all.push(pts[pi])
            }
            if (!all.length)
                return

            var padL = 56
            var padR = 18
            var padT = 16
            var padB = 44

            var w = width - padL - padR
            var h = height - padT - padB
            if (w <= 0 || h <= 0)
                return

            var minX = all[0].x
            var maxX = all[0].x
            var minY = all[0].y
            var maxY = all[0].y
            for (var k = 1; k < all.length; ++k) {
                minX = Math.min(minX, all[k].x)
                maxX = Math.max(maxX, all[k].x)
                minY = Math.min(minY, all[k].y)
                maxY = Math.max(maxY, all[k].y)
            }
            if (minX === maxX) { maxX = minX + 1 }
            if (minY === maxY) { maxY = minY + 1 }

            function xToPx(x) { return padL + (x - minX) / (maxX - minX) * w }
            function yToPx(y) { return padT + (1 - (y - minY) / (maxY - minY)) * h }

            // 背景网格
            ctx.save()
            ctx.strokeStyle = "#eee"
            ctx.lineWidth = 1
            var gridX = 10
            for (var gx = 0; gx <= gridX; ++gx) {
                var x = padL + gx / gridX * w
                ctx.beginPath()
                ctx.moveTo(x, padT)
                ctx.lineTo(x, padT + h)
                ctx.stroke()
            }
            var gridY = 8
            for (var gy = 0; gy <= gridY; ++gy) {
                var y = padT + gy / gridY * h
                ctx.beginPath()
                ctx.moveTo(padL, y)
                ctx.lineTo(padL + w, y)
                ctx.stroke()
            }

            // 坐标轴
            ctx.strokeStyle = "#ddd"
            ctx.lineWidth = 1
            ctx.beginPath()
            ctx.rect(padL, padT, w, h)
            ctx.stroke()

            // 轴标注（简单）
            ctx.fillStyle = "#666"
            ctx.font = "10px sans-serif"
            ctx.fillText("Potential / V", padL + w - 90, padT + h + 28)
            ctx.save()
            ctx.translate(14, padT + h / 2)
            ctx.rotate(-Math.PI / 2)
            ctx.fillText("Current / i-e6A", 0, 0)
            ctx.restore()

            // 画折线
            for (var si2 = 0; si2 < sers.length; ++si2) {
                var pts2 = sers[si2].points
                if (!pts2 || pts2.length < 2)
                    continue
                ctx.strokeStyle = sers[si2].color || "#d32f2f"
                ctx.lineWidth = 1.8
                ctx.beginPath()
                for (var p2 = 0; p2 < pts2.length; ++p2) {
                    var px = xToPx(pts2[p2].x)
                    var py = yToPx(pts2[p2].y)
                    if (p2 === 0)
                        ctx.moveTo(px, py)
                    else
                        ctx.lineTo(px, py)
                }
                ctx.stroke()
            }
            ctx.restore()
        }
    }

    Component.onCompleted: canvas.requestPaint()
    onSeriesChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()
}

