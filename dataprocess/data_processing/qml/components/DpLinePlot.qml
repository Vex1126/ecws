import QtQuick
import QtQuick.Controls
import ec.DataProcessing 1.0

Rectangle {
    id: root
    radius: DpMetrics.radiusLg
    color: plotBackground
    border.color: DpTheme.border
    border.width: DpMetrics.borderWidth

    property string title: ""
    property var points: []
    property var overlays: []
    property var peaks: []
    property string xLabel: ""
    property string yLabel: ""
    property color lineColor: DpTheme.primary
    property color plotBackground: DpTheme.card
    property color axisColor: DpTheme.textMuted
    property bool grid: true
    property bool markers: false
    property bool legend: true
    property real lineWidth: 1.8
    property int fontSize: DpTypography.defaultPlotFont

    onPointsChanged: canvas.requestPaint()
    onOverlaysChanged: canvas.requestPaint()
    onPeaksChanged: canvas.requestPaint()
    onGridChanged: canvas.requestPaint()
    onMarkersChanged: canvas.requestPaint()
    onLineWidthChanged: canvas.requestPaint()
    onPlotBackgroundChanged: canvas.requestPaint()

    function bounds(allSeries) {
        var minX = 0, maxX = 1, minY = 0, maxY = 1
        var initialized = false
        for (var s = 0; s < allSeries.length; ++s) {
            var arr = allSeries[s]
            for (var i = 0; i < arr.length; ++i) {
                var p = arr[i]
                if (!initialized) {
                    minX = maxX = p.x
                    minY = maxY = p.y
                    initialized = true
                } else {
                    minX = Math.min(minX, p.x)
                    maxX = Math.max(maxX, p.x)
                    minY = Math.min(minY, p.y)
                    maxY = Math.max(maxY, p.y)
                }
            }
        }
        if (Math.abs(maxX - minX) < 1e-9)
            maxX = minX + 1
        if (Math.abs(maxY - minY) < 1e-9)
            maxY = minY + 1
        var yPad = (maxY - minY) * 0.08
        return { minX: minX, maxX: maxX, minY: minY - yPad, maxY: maxY + yPad }
    }

    function mapX(x, b, left, width) {
        return left + (x - b.minX) / (b.maxX - b.minX) * width
    }

    function mapY(y, b, top, height) {
        return top + height - (y - b.minY) / (b.maxY - b.minY) * height
    }

    function drawSeries(ctx, series, b, left, top, width, height, color, dash) {
        if (!series || series.length < 2)
            return
        ctx.save()
        ctx.strokeStyle = color
        ctx.lineWidth = root.lineWidth
        if (dash)
            ctx.setLineDash([5, 4])
        ctx.beginPath()
        ctx.moveTo(mapX(series[0].x, b, left, width), mapY(series[0].y, b, top, height))
        for (var i = 1; i < series.length; ++i)
            ctx.lineTo(mapX(series[i].x, b, left, width), mapY(series[i].y, b, top, height))
        ctx.stroke()
        ctx.setLineDash([])
        if (root.markers) {
            ctx.fillStyle = color
            for (i = 0; i < series.length; i += Math.max(1, Math.floor(series.length / 50))) {
                ctx.beginPath()
                ctx.arc(mapX(series[i].x, b, left, width), mapY(series[i].y, b, top, height), 1.8, 0, Math.PI * 2)
                ctx.fill()
            }
        }
        ctx.restore()
    }

    Canvas {
        id: canvas
        anchors.fill: parent
        anchors.margins: DpMetrics.plotMargin

        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            ctx.clearRect(0, 0, width, height)
            ctx.fillStyle = root.plotBackground
            ctx.fillRect(0, 0, width, height)
            var left = 58
            var right = 18
            var top = root.title.length > 0 ? 34 : 16
            var bottom = 42
            var plotW = Math.max(10, width - left - right)
            var plotH = Math.max(10, height - top - bottom)
            var series = [root.points]
            for (var i = 0; i < root.overlays.length; ++i)
                series.push(root.overlays[i].points || [])
            var b = root.bounds(series)

            ctx.font = root.fontSize + "px " + DpTypography.chartFamily
            if (root.title.length > 0) {
                ctx.fillStyle = DpTheme.text
                ctx.fillText(root.title, left, 19)
            }

            ctx.strokeStyle = root.axisColor
            ctx.lineWidth = 1
            ctx.beginPath()
            ctx.moveTo(left, top)
            ctx.lineTo(left, top + plotH)
            ctx.lineTo(left + plotW, top + plotH)
            ctx.stroke()

            for (i = 0; i <= 5; ++i) {
                var x = left + plotW * i / 5
                var y = top + plotH * i / 5
                if (root.grid) {
                    ctx.strokeStyle = root.plotBackground === DpTheme.panelDark ? DpTheme.plotGridDark : DpTheme.plotGrid
                    ctx.beginPath()
                    ctx.moveTo(x, top)
                    ctx.lineTo(x, top + plotH)
                    ctx.moveTo(left, y)
                    ctx.lineTo(left + plotW, y)
                    ctx.stroke()
                }
                ctx.fillStyle = root.axisColor
                ctx.fillText((b.minX + (b.maxX - b.minX) * i / 5).toFixed(2), x - 16, top + plotH + 18)
                ctx.fillText((b.maxY - (b.maxY - b.minY) * i / 5).toFixed(2), 4, y + 4)
            }

            drawSeries(ctx, root.points, b, left, top, plotW, plotH, root.lineColor, false)
            for (i = 0; i < root.overlays.length; ++i) {
                var ov = root.overlays[i]
                drawSeries(ctx, ov.points || [], b, left, top, plotW, plotH, ov.color || DpTheme.dataAccent, true)
            }

            for (i = 0; i < root.peaks.length; ++i) {
                var pk = root.peaks[i]
                var px = mapX(pk.x, b, left, plotW)
                var py = mapY(pk.y, b, top, plotH)
                ctx.fillStyle = pk.kind === "max" ? DpTheme.success : DpTheme.danger
                ctx.beginPath()
                ctx.arc(px, py, 5, 0, Math.PI * 2)
                ctx.fill()
                ctx.fillStyle = root.axisColor
                ctx.fillText((pk.kind === "max" ? "氧化峰 " : "还原峰 ") + pk.x.toFixed(3), px + 8, py - 8)
            }

            ctx.fillStyle = root.axisColor
            ctx.fillText(root.xLabel, left + plotW / 2 - 34, height - 8)
            ctx.save()
            ctx.translate(14, top + plotH / 2 + 36)
            ctx.rotate(-Math.PI / 2)
            ctx.fillText(root.yLabel, 0, 0)
            ctx.restore()

            if (root.legend) {
                ctx.fillStyle = root.lineColor
                ctx.fillRect(left + plotW - 126, top + 5, 14, 3)
                ctx.fillStyle = root.axisColor
                ctx.fillText(qsTr("当前数据"), left + plotW - 106, top + 9)
            }
        }
    }
}
