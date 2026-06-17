import QtQuick
import QtQuick.Controls
import Ms.RealtimeMonitor 1.0

Item {
    id: root

    property var dataPoints: []
    property string seriesKey: "current"
    property bool showGrid: true
    property bool darkBg: false
    property int fontSize: 11
    property bool showLatestMarker: true
    property bool lockYAxis: false
    property real lockedYMin: NaN
    property real lockedYMax: NaN
    property string xAxisLabel: qsTr("时间 t / s")
    property string yAxisLabel: qsTr("电流 I / μA")

    readonly property color canvasBg: darkBg ? "#0D1117" : RmDialogTheme.cardBg
    readonly property color gridColor: darkBg ? "#30363D" : "#E5E7EB"
    readonly property color axisColor: darkBg ? "#484F58" : "#CBD5E1"
    readonly property color tickColor: darkBg ? "#8B949E" : "#6B7280"
    readonly property var latestPoint: {
        var pts = dataPoints || []
        return pts.length ? pts[pts.length - 1] : null
    }

    function computeYDomain() {
        var pts = dataPoints || []
        if (!pts.length)
            return { min: -100, max: 100 }

        var min = Number(pts[0][seriesKey] || 0)
        var max = min
        for (var i = 1; i < pts.length; ++i) {
            var v = Number(pts[i][seriesKey] || 0)
            min = Math.min(min, v)
            max = Math.max(max, v)
        }

        if (lockYAxis && !isNaN(lockedYMin) && !isNaN(lockedYMax))
            return { min: lockedYMin, max: lockedYMax }

        var pad = Math.max((max - min) * 0.12, 8)
        return { min: Math.floor(min - pad), max: Math.ceil(max + pad) }
    }

    Rectangle {
        anchors.fill: parent
        color: root.canvasBg
    }

    Canvas {
        id: canvas
        anchors.fill: parent
        antialiasing: true

        onPaint: {
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)

            var pts = root.dataPoints || []
            var padL = 52
            var padR = 20
            var padT = 20
            var padB = 40
            var w = width - padL - padR
            var h = height - padT - padB
            if (w <= 0 || h <= 0)
                return

            var domain = root.computeYDomain()
            var minY = domain.min
            var maxY = domain.max
            var minX = 0
            var maxX = 1

            if (pts.length) {
                minX = Number(pts[0].t || 0)
                maxX = Number(pts[0].t || 0)
                for (var i = 1; i < pts.length; ++i) {
                    minX = Math.min(minX, Number(pts[i].t || 0))
                    maxX = Math.max(maxX, Number(pts[i].t || 0))
                }
            }
            if (minX === maxX)
                maxX = minX + 1

            function xPx(x) { return padL + (x - minX) / (maxX - minX) * w }
            function yPx(y) { return padT + (1 - (y - minY) / (maxY - minY)) * h }

            if (root.showGrid) {
                ctx.strokeStyle = root.gridColor
                ctx.lineWidth = 1
                ctx.setLineDash([3, 3])
                for (var gx = 0; gx <= 10; ++gx) {
                    var gridX = padL + gx / 10 * w
                    ctx.beginPath()
                    ctx.moveTo(gridX, padT)
                    ctx.lineTo(gridX, padT + h)
                    ctx.stroke()
                }
                for (var gy = 0; gy <= 8; ++gy) {
                    var gridY = padT + gy / 8 * h
                    ctx.beginPath()
                    ctx.moveTo(padL, gridY)
                    ctx.lineTo(padL + w, gridY)
                    ctx.stroke()
                }
                ctx.setLineDash([])
            }

            ctx.strokeStyle = root.axisColor
            ctx.lineWidth = 1
            ctx.strokeRect(padL, padT, w, h)

            if (minY <= 0 && maxY >= 0) {
                var zeroY = yPx(0)
                ctx.strokeStyle = root.axisColor
                ctx.lineWidth = 1
                ctx.setLineDash([2, 2])
                ctx.beginPath()
                ctx.moveTo(padL, zeroY)
                ctx.lineTo(padL + w, zeroY)
                ctx.stroke()
                ctx.setLineDash([])
            }

            ctx.fillStyle = root.tickColor
            ctx.font = String(root.fontSize) + "px sans-serif"
            ctx.textAlign = "center"
            ctx.fillText(root.xAxisLabel, padL + w / 2, padT + h + 30)

            ctx.save()
            ctx.translate(14, padT + h / 2)
            ctx.rotate(-Math.PI / 2)
            ctx.textAlign = "center"
            ctx.fillText(root.yAxisLabel, 0, 0)
            ctx.restore()

            if (pts.length) {
                ctx.strokeStyle = RmDialogTheme.seriesCurrent
                ctx.lineWidth = 1.6
                ctx.beginPath()
                for (var p = 0; p < pts.length; ++p) {
                    var px = xPx(Number(pts[p].t || 0))
                    var py = yPx(Number(pts[p][root.seriesKey] || 0))
                    if (p === 0)
                        ctx.moveTo(px, py)
                    else
                        ctx.lineTo(px, py)
                }
                ctx.stroke()

                if (root.showLatestMarker) {
                    var last = pts[pts.length - 1]
                    var lx = xPx(Number(last.t || 0))
                    var ly = yPx(Number(last[root.seriesKey] || 0))
                    ctx.fillStyle = RmDialogTheme.dangerColor
                    ctx.beginPath()
                    ctx.arc(lx, ly, 4.5, 0, Math.PI * 2)
                    ctx.fill()
                    ctx.strokeStyle = "#FFFFFF"
                    ctx.lineWidth = 1.5
                    ctx.stroke()
                }
            }
        }
    }

    function requestRepaint() {
        canvas.requestPaint()
    }

    onDataPointsChanged: requestRepaint()
    onWidthChanged: requestRepaint()
    onHeightChanged: requestRepaint()
    onShowGridChanged: requestRepaint()
    onDarkBgChanged: requestRepaint()
    onFontSizeChanged: requestRepaint()
    onSeriesKeyChanged: requestRepaint()
    onLockYAxisChanged: requestRepaint()
    onLockedYMinChanged: requestRepaint()
    onLockedYMaxChanged: requestRepaint()
}
