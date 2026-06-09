import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

Rectangle {
    id: root

    property var theme: null
    property var rows: []
    property var overlayRows: []
    property string overlayLegend: qsTr("拟合")
    property bool showFrequency: true
    property bool includeResidualsTab: false
    /** DearEIS DataSetsTab: always show spectrum when rows exist; fitting uses plotDataReady gate. */
    property bool dataSetMode: false
    property bool plotDataReady: false
    property string emptyPlotMessage: qsTr("执行拟合后显示图表")
    /** When true, draw series legend on the plot canvas. */
    property bool showLegend: true
    property int currentTabIndex: 0
    /** Cap points painted per series (fitting overlay can be thousands of freqs). */
    property int maxPlotPoints: 500
    /** When true, plot Y = 1/Z instead of Z (DearEIS Parameters admittance toggle). */
    property bool useAdmittance: false

    readonly property bool hasPlotData: dataSetMode ? (rows.length > 0) : plotDataReady

    function colorLuminance(c) {
        return c.r * 0.299 + c.g * 0.587 + c.b * 0.114
    }

    /** Checkbox labels sit on the light plot surface — darker than parent theme when theme is light-on-dark. */
    readonly property color controlLabelColor: {
        var base = (theme && theme.textPrimary !== undefined) ? theme.textPrimary : Theme.textPrimary
        if (colorLuminance(base) > 0.55)
            return Theme.inputTextColor
        return Qt.darker(base, 1.18)
    }

    function plotRow(row) {
        if (!useAdmittance || !row)
            return row
        var re = Number(row.re || 0)
        var imZ = -Number(row.negIm || 0)
        var den = re * re + imZ * imZ
        if (den < 1e-30)
            return row
        var yre = re / den
        var yim = -imZ / den
        var mod = Math.sqrt(yre * yre + yim * yim)
        var phase = Math.atan2(yim, yre) * 180 / Math.PI
        return {
            freq: row.freq,
            re: yre,
            negIm: -yim,
            mod: mod,
            negPhase: -phase,
            hidden: row.hidden,
            index: row.index
        }
    }

    /** When true, skip Canvas repaints (fitting busy / panel teardown). */
    property bool suspendPaint: false

    property bool _paintScheduled: false
    property bool _inPaint: false
    property bool _heavyPaintLogged: false

    function extendPlotRange(series, kind, residualMode) {
        var minX = 1e99, maxX = -1e99, minY1 = 1e99, maxY1 = -1e99, minY2 = 1e99, maxY2 = -1e99
        for (var i = 0; i < series.length; ++i) {
            var px, py1, py2
            if (residualMode) {
                px = safeLog10(series[i].freq)
                py1 = Number(series[i].resMod || 0)
                py2 = Number(series[i].resRe || 0)
            } else if (kind === "bode") {
                px = safeLog10(series[i].freq)
                py1 = Number(series[i].mod || 0)
                py2 = Number(series[i].negPhase || 0)
            } else if (kind === "impedance") {
                px = safeLog10(series[i].freq)
                py1 = Number(series[i].re || 0)
                py2 = Number(series[i].negIm || 0)
            } else {
                px = Number(series[i].re || 0)
                py1 = Number(series[i].negIm || 0)
                py2 = py1
            }
            minX = Math.min(minX, px)
            maxX = Math.max(maxX, px)
            minY1 = Math.min(minY1, py1)
            maxY1 = Math.max(maxY1, py1)
            minY2 = Math.min(minY2, py2)
            maxY2 = Math.max(maxY2, py2)
        }
        return { minX: minX, maxX: maxX, minY1: minY1, maxY1: maxY1, minY2: minY2, maxY2: maxY2 }
    }

    function drawSeriesXY(ctx, xs, ys, strokeColor, fillColor, drawLine) {
        if (!xs.length)
            return
        ctx.strokeStyle = strokeColor
        ctx.fillStyle = fillColor
        ctx.lineWidth = 1.5
        if (drawLine !== false) {
            ctx.beginPath()
            ctx.moveTo(xs[0], ys[0])
            for (var pi = 1; pi < xs.length; ++pi)
                ctx.lineTo(xs[pi], ys[pi])
            ctx.stroke()
        }
        for (var di = 0; di < xs.length; ++di) {
            ctx.beginPath()
            ctx.arc(xs[di], ys[di], 2.8, 0, Math.PI * 2)
            ctx.fill()
        }
    }

    function mergePlotRange(a, b) {
        if (!b || b.minX > 1e90)
            return a
        if (!a || a.minX > 1e90)
            return b
        return {
            minX: Math.min(a.minX, b.minX),
            maxX: Math.max(a.maxX, b.maxX),
            minY1: Math.min(a.minY1, b.minY1),
            maxY1: Math.max(a.maxY1, b.maxY1),
            minY2: Math.min(a.minY2, b.minY2),
            maxY2: Math.max(a.maxY2, b.maxY2)
        }
    }

    function seriesXY(series, kind, residualMode, padL, w, padT, h,
                      minX, maxX, minY1, maxY1, minY2, maxY2, useY2) {
        var xs = [], ys = []
        var xSpan = maxX - minX
        var y1Span = maxY1 - minY1
        var y2Span = maxY2 - minY2
        for (var i = 0; i < series.length; ++i) {
            var vx, vy
            if (residualMode) {
                vx = safeLog10(series[i].freq)
                vy = useY2 ? Number(series[i].resRe || 0) : Number(series[i].resMod || 0)
            } else if (kind === "bode") {
                vx = safeLog10(series[i].freq)
                vy = useY2 ? Number(series[i].negPhase || 0) : Number(series[i].mod || 0)
            } else if (kind === "impedance") {
                vx = safeLog10(series[i].freq)
                vy = useY2 ? Number(series[i].negIm || 0) : Number(series[i].re || 0)
            } else {
                vx = Number(series[i].re || 0)
                vy = Number(series[i].negIm || 0)
            }
            xs.push(padL + (vx - minX) / xSpan * w)
            if (useY2)
                ys.push(padT + (maxY2 - vy) / y2Span * h)
            else
                ys.push(padT + (maxY1 - vy) / y1Span * h)
        }
        return { xs: xs, ys: ys }
    }

    function legendItemsForKind(kind, overlayPts) {
        var items = []
        if (kind === "nyquist") {
            items.push({ color: "#1996C6", label: qsTr("数据") })
            if (overlayPts.length > 0)
                items.push({ color: "#C76A34", label: overlayLegend })
        } else if (kind === "bode") {
            items.push({ color: "#1996C6", label: useAdmittance ? "|Y|" : "Mod" })
            items.push({ color: "#C76A34", label: "Phase" })
        } else if (kind === "impedance") {
            items.push({ color: "#1996C6", label: useAdmittance ? "Re(Y)" : "Re" })
            items.push({ color: "#C76A34", label: useAdmittance ? "Im(Y)" : "Im" })
        } else if (kind === "residuals") {
            items.push({ color: "#1996C6", label: "|ΔZ|" })
            items.push({ color: "#C76A34", label: "Re(ΔZ)" })
        }
        return items
    }

    function drawPlotLegend(ctx, padL, w, kind, overlayPts) {
        if (!root.showLegend)
            return
        var items = legendItemsForKind(kind, overlayPts)
        if (!items.length)
            return
        var swatch = 10
        var swatchGap = 6
        var itemGap = 20
        var legendY = 14
        ctx.font = "11px sans-serif"
        ctx.textBaseline = "middle"
        ctx.textAlign = "left"
        var totalW = 0
        for (var i = 0; i < items.length; ++i) {
            if (i > 0)
                totalW += itemGap
            totalW += swatch + swatchGap + ctx.measureText(items[i].label).width
        }
        var x = padL + Math.max(0, (w - totalW) / 2)
        for (var j = 0; j < items.length; ++j) {
            var item = items[j]
            ctx.fillStyle = item.color
            ctx.fillRect(x, legendY - swatch / 2, swatch, swatch)
            ctx.fillStyle = "#6B7280"
            ctx.fillText(item.label, x + swatch + swatchGap, legendY)
            x += swatch + swatchGap + ctx.measureText(item.label).width
            if (j < items.length - 1)
                x += itemGap
        }
    }

    function executePlotPaint(canvas) {
        if (root.suspendPaint || root._inPaint)
            return
        root._inPaint = true
        var ctx = canvas.getContext("2d")
        ctx.clearRect(0, 0, canvas.width, canvas.height)
        var kind = tabKind()
        var padL = 56, padR = kind === "bode" ? 48 : 20, padT = 28, padB = 44
        var w = canvas.width - padL - padR
        var h = canvas.height - padT - padB
        if (w <= 0 || h <= 0) {
            root._inPaint = false
            return
        }
        ctx.strokeStyle = "#E5EAF1"
        ctx.lineWidth = 1
        for (var gx = 0; gx <= 5; ++gx) {
            var gridX = padL + gx / 5 * w
            ctx.beginPath()
            ctx.moveTo(gridX, padT)
            ctx.lineTo(gridX, padT + h)
            ctx.stroke()
        }
        for (var gy = 0; gy <= 5; ++gy) {
            var gridY = padT + gy / 5 * h
            ctx.beginPath()
            ctx.moveTo(padL, gridY)
            ctx.lineTo(padL + w, gridY)
            ctx.stroke()
        }
        ctx.fillStyle = "#6B7280"
        ctx.font = "11px sans-serif"
        var xLabel = kind === "nyquist"
            ? (useAdmittance ? "Re(Y) (S)" : "Re(Z) (Ω)")
            : "f (Hz)"
        var yLabel = kind === "nyquist"
            ? (useAdmittance ? "Im(Y) (S)" : "-Im(Z) (Ω)")
            : (kind === "bode"
               ? (useAdmittance ? "|Y| (S)" : "Mod(Z) (Ω)")
               : (kind === "residuals" ? "|ΔZ| (Ω)" : (useAdmittance ? "Re(Y) (S)" : "Re(Z) (Ω)")))
        ctx.fillText(xLabel, padL + w / 2 - 24, canvas.height - 8)
        ctx.save()
        ctx.translate(12, padT + h / 2)
        ctx.rotate(-Math.PI / 2)
        ctx.fillText(yLabel, -34, 0)
        ctx.restore()
        if (!hasPlotData) {
            ctx.fillStyle = Theme.textDisabled
            ctx.font = "12px sans-serif"
            ctx.textAlign = "center"
            ctx.textBaseline = "middle"
            ctx.fillText(emptyPlotMessage, padL + w / 2, padT + h / 2)
            root._inPaint = false
            return
        }
        var pts = visiblePointsSortedByFreq()
        var overlayPts = visiblePointsSortedByFreq(overlayRows)
        var resPts = kind === "residuals" ? residualPoints() : []
        if (!pts.length && !overlayPts.length && !resPts.length) {
            root._inPaint = false
            return
        }
        var r = { minX: 1e99, maxX: -1e99, minY1: 1e99, maxY1: -1e99, minY2: 1e99, maxY2: -1e99 }
        if (kind === "residuals") {
            if (resPts.length)
                r = extendPlotRange(resPts, kind, true)
        } else {
            if (pts.length)
                r = mergePlotRange(r, extendPlotRange(pts, kind, false))
            if (overlayPts.length)
                r = mergePlotRange(r, extendPlotRange(overlayPts, kind, false))
        }
        var minX = r.minX, maxX = r.maxX, minY1 = r.minY1, maxY1 = r.maxY1, minY2 = r.minY2, maxY2 = r.maxY2
        if (minX === maxX) { minX -= 1; maxX += 1 }
        if (minY1 === maxY1) { minY1 -= 1; maxY1 += 1 }
        if (minY2 === maxY2) { minY2 -= 1; maxY2 += 1 }
        if (kind === "residuals" && resPts.length > 0) {
            var s0 = seriesXY(resPts, kind, true, padL, w, padT, h, minX, maxX, minY1, maxY1, minY2, maxY2, false)
            drawSeriesXY(ctx, s0.xs, s0.ys, "#1996C6", "#1996C6", true)
            var s1 = seriesXY(resPts, kind, true, padL, w, padT, h, minX, maxX, minY1, maxY1, minY2, maxY2, true)
            drawSeriesXY(ctx, s1.xs, s1.ys, "#C76A34", "#C76A34", true)
        } else if (kind === "bode") {
            var b0 = seriesXY(pts, kind, false, padL, w, padT, h, minX, maxX, minY1, maxY1, minY2, maxY2, false)
            drawSeriesXY(ctx, b0.xs, b0.ys, "#1996C6", "#1996C6", true)
            var b1 = seriesXY(pts, kind, false, padL, w, padT, h, minX, maxX, minY1, maxY1, minY2, maxY2, true)
            drawSeriesXY(ctx, b1.xs, b1.ys, "#C76A34", "#C76A34", true)
        } else if (kind === "impedance") {
            var i0 = seriesXY(pts, kind, false, padL, w, padT, h, minX, maxX, minY1, maxY1, minY2, maxY2, false)
            drawSeriesXY(ctx, i0.xs, i0.ys, "#1996C6", "#1996C6", true)
            var i1 = seriesXY(pts, kind, false, padL, w, padT, h, minX, maxX, minY1, maxY1, minY2, maxY2, true)
            drawSeriesXY(ctx, i1.xs, i1.ys, "#C76A34", "#C76A34", true)
        } else {
            if (pts.length > 0) {
                var n0 = seriesXY(pts, kind, false, padL, w, padT, h, minX, maxX, minY1, maxY1, minY2, maxY2, false)
                drawSeriesXY(ctx, n0.xs, n0.ys, "#1996C6", "#1996C6", true)
            }
            if (overlayPts.length > 0) {
                var n1 = seriesXY(overlayPts, kind, false, padL, w, padT, h, minX, maxX, minY1, maxY1, minY2, maxY2, false)
                drawSeriesXY(ctx, n1.xs, n1.ys, "#C76A34", "#C76A34", true)
            }
        }
        if (kind === "bode") {
            ctx.save()
            ctx.translate(canvas.width - 10, padT + h / 2)
            ctx.rotate(Math.PI / 2)
            ctx.fillText("-Phase(Z) (°)", -44, 0)
            ctx.restore()
        } else if (kind === "impedance") {
            ctx.save()
            ctx.translate(canvas.width - 10, padT + h / 2)
            ctx.rotate(Math.PI / 2)
            ctx.fillText(useAdmittance ? "Im(Y) (S)" : "-Im(Z) (Ω)", -44, 0)
            ctx.restore()
        }
        drawPlotLegend(ctx, padL, w, kind, overlayPts)
        root._inPaint = false
    }

    function schedulePaint() {
        if (root.suspendPaint || !root.hasPlotData)
            return
        paintCoalesceTimer.restart()
    }

    Timer {
        id: paintCoalesceTimer
        interval: 32
        repeat: false
        onTriggered: {
            if (root.suspendPaint || !root.hasPlotData)
                return
            plotCanvas.requestPaint()
        }
    }

    readonly property var plotTabs: includeResidualsTab
        ? ["Nyquist", "Bode", qsTr("Real & imag."), qsTr("残差")]
        : ["Nyquist", "Bode", qsTr("Real & imag.")]

    function tabKind() {
        if (currentTabIndex === 0)
            return "nyquist"
        if (currentTabIndex === 1)
            return "bode"
        if (includeResidualsTab && currentTabIndex === 3)
            return "residuals"
        if (currentTabIndex === 2)
            return "impedance"
        return "nyquist"
    }

    function residualPoints() {
        var data = visiblePointsSortedByFreq(rows)
        var fit = visiblePointsSortedByFreq(overlayRows)
        var out = []
        if (!data.length || !fit.length)
            return out
        var fitByFreq = {}
        for (var j = 0; j < fit.length; ++j) {
            var fk = String(Number(fit[j].freq || 0))
            fitByFreq[fk] = fit[j]
        }
        for (var i = 0; i < data.length; ++i) {
            var df = data[i]
            var ff = fitByFreq[String(Number(df.freq || 0))]
            if (!ff)
                continue
            var dr = Number(df.re || 0) - Number(ff.re || 0)
            var di = Number(df.negIm || 0) - Number(ff.negIm || 0)
            out.push({
                freq: df.freq,
                resRe: dr,
                resIm: di,
                resMod: Math.sqrt(dr * dr + di * di)
            })
        }
        return out
    }

    color: "#FFFFFF"
    border.color: "#E2E8F0"
    border.width: 1

    function visiblePointsSortedByFreq(sourceRows) {
        var pts = []
        var src = sourceRows !== undefined ? sourceRows : rows
        if (!src)
            return pts
        for (var i = 0; i < src.length; ++i) {
            if (!src[i].hidden)
                pts.push(plotRow(src[i]))
        }
        pts.sort(function(a, b) {
            return Number(a.freq || 0) - Number(b.freq || 0)
        })
        var cap = root.maxPlotPoints
        if (cap > 0 && pts.length > cap) {
            var slim = []
            var step = pts.length / cap
            for (var j = 0; j < pts.length && slim.length < cap; j += Math.max(1, Math.floor(step)))
                slim.push(pts[j])
            return slim
        }
        return pts
    }

    function safeLog10(v) {
        var n = Number(v)
        return Math.log10(Math.max(1e-12, n))
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 44

            EisUnderlineTabBar {
                anchors.fill: parent
                tabs: root.plotTabs
                currentIndex: root.currentTabIndex
                onTabClicked: function(index) { root.currentTabIndex = index }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            Canvas {
                id: plotCanvas
                anchors.fill: parent
                anchors.margins: 8
                antialiasing: true

                onPaint: {
                    if (root.suspendPaint)
                        return
                    if (!root._heavyPaintLogged) {
                        root._heavyPaintLogged = true
                        console.warn("[EIS heavy] plotPanel onPaint enter")
                    }
                    root.executePlotPaint(plotCanvas)
                }

                Connections {
                    target: root
                    function onRowsChanged() { root.schedulePaint() }
                    function onOverlayRowsChanged() { root.schedulePaint() }
                    function onHasPlotDataChanged() { root.schedulePaint() }
                    function onPlotDataReadyChanged() { root.schedulePaint() }
                    function onDataSetModeChanged() { root.schedulePaint() }
                    function onSuspendPaintChanged() {
                        if (!root.suspendPaint)
                            root.schedulePaint()
                    }
                }
                Connections {
                    target: root
                    function onCurrentTabIndexChanged() { root.schedulePaint() }
                    function onUseAdmittanceChanged() { root.schedulePaint() }
                    function onShowLegendChanged() { root.schedulePaint() }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 32
            Layout.leftMargin: 12
            CheckBox {
                id: showLegendCheck
                visible: root.hasPlotData
                checked: root.showLegend
                onToggled: root.showLegend = checked
                text: qsTr("显示图例")
                contentItem: Label {
                    text: parent.text
                    color: root.controlLabelColor
                    font.pixelSize: Theme.fontSizeSmall
                    leftPadding: parent.indicator.width + 6
                    verticalAlignment: Text.AlignVCenter
                }
            }
            CheckBox {
                id: showFreqCheck
                visible: root.tabKind() === "nyquist"
                checked: root.showFrequency
                onToggled: root.showFrequency = checked
                text: qsTr("显示频率")
                contentItem: Label {
                    text: parent.text
                    color: root.controlLabelColor
                    font.pixelSize: Theme.fontSizeSmall
                    leftPadding: parent.indicator.width + 6
                    verticalAlignment: Text.AlignVCenter
                }
            }
            Item { Layout.fillWidth: true }
        }
    }
}
