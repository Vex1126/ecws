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
    property string _hoveredFreqText: ""
    property real _hoverTooltipX: 0
    property real _hoverTooltipY: 0

    readonly property real nyquistHitRadius: 12
    /** Per-tab plot view (zoom/pan), keyed by tabKind(). */
    property var _plotViewStates: ({})
    property bool _plotPanning: false
    property real _plotPanLastX: 0
    property real _plotPanLastY: 0
    readonly property real plotZoomMinSpanFactor: 0.08
    readonly property real plotZoomMaxSpanFactor: 12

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

    function collectSeriesRange(kind, pts, overlayPts, resPts) {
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
        return r
    }

    function ensureNonZeroSpan(r) {
        var minX = r.minX
        var maxX = r.maxX
        var minY1 = r.minY1
        var maxY1 = r.maxY1
        var minY2 = r.minY2
        var maxY2 = r.maxY2
        if (minX === maxX) {
            minX -= 1
            maxX += 1
        }
        if (minY1 === maxY1) {
            minY1 -= 1
            maxY1 += 1
        }
        if (minY2 === maxY2) {
            minY2 -= 1
            maxY2 += 1
        }
        return {
            minX: minX, maxX: maxX,
            minY1: minY1, maxY1: maxY1,
            minY2: minY2, maxY2: maxY2
        }
    }

    function niceTickStep(span, maxTicks) {
        if (!isFinite(span) || span <= 0)
            return 1
        var rough = span / Math.max(2, maxTicks - 1)
        var exp = Math.floor(Math.log10(rough))
        var frac = rough / Math.pow(10, exp)
        var niceFrac
        if (frac <= 1)
            niceFrac = 1
        else if (frac <= 2)
            niceFrac = 2
        else if (frac <= 2.5)
            niceFrac = 2.5
        else if (frac <= 5)
            niceFrac = 5
        else
            niceFrac = 10
        return niceFrac * Math.pow(10, exp)
    }

    function snapAxisBounds(minVal, maxVal, tickStep) {
        var lo = Math.floor(minVal / tickStep) * tickStep
        var hi = Math.ceil(maxVal / tickStep) * tickStep
        if (hi <= lo)
            hi = lo + tickStep
        return { min: lo, max: hi }
    }

    function formatAxisTick(value) {
        var v = Number(value)
        if (!isFinite(v))
            return ""
        if (Math.abs(v) < 1e-10)
            return "0"
        var av = Math.abs(v)
        if (av >= 1000)
            return v.toExponential(1)
        if (av >= 100)
            return String(Math.round(v))
        if (av >= 10)
            return String(Math.round(v * 10) / 10)
        if (av >= 1)
            return String(Math.round(v * 100) / 100)
        return v.toExponential(2)
    }

    /**
     * DearEIS Nyquist uses equal_aspects=True — same Ω-per-pixel on Re and -Im axes.
     * Shared by auto-fit, wheel zoom, and pan so arc shape never stretches.
     */
    function nyquistEqualAspectExtents(dataRange, plotW, plotH, centerX, centerY) {
        var margin = 0.08
        var cx = centerX !== undefined ? centerX
            : (dataRange.minX + dataRange.maxX) / 2
        var cy = centerY !== undefined ? centerY
            : (dataRange.minY1 + dataRange.maxY1) / 2
        var dx = (dataRange.maxX - dataRange.minX) * (1 + margin)
        var dy = (dataRange.maxY1 - dataRange.minY1) * (1 + margin)
        if (dx < 1e-9)
            dx = Math.max(Math.abs(cx) * 0.2, 1)
        if (dy < 1e-9)
            dy = Math.max(Math.abs(cy) * 0.2, 1)

        var pw = Math.max(plotW, 1)
        var ph = Math.max(plotH, 1)
        var dataPerPx = Math.max(dx / pw, dy / ph)
        var halfW = dataPerPx * pw / 2
        var halfH = dataPerPx * ph / 2

        var minX = cx - halfW
        var maxX = cx + halfW
        var minY = cy - halfH
        var maxY = cy + halfH
        return {
            minX: minX,
            maxX: maxX,
            minY1: minY,
            maxY1: maxY,
            minY2: minY,
            maxY2: maxY,
            xTickStep: niceTickStep(maxX - minX, 6),
            yTickStep: niceTickStep(maxY - minY, 6)
        }
    }

    function nyquistViewFromFocus(focusX, focusY, relX, relY, halfW, halfH) {
        return {
            minX: focusX - relX * 2 * halfW,
            maxX: focusX + (1 - relX) * 2 * halfW,
            minY: focusY - (1 - relY) * 2 * halfH,
            maxY: focusY + relY * 2 * halfH
        }
    }

    function freqPlotAxisExtents(dataRange) {
        var margin = 0.08
        var axes = ensureNonZeroSpan(dataRange)
        var xSpan = (axes.maxX - axes.minX) * (1 + margin)
        var y1Span = (axes.maxY1 - axes.minY1) * (1 + margin)
        var y2Span = (axes.maxY2 - axes.minY2) * (1 + margin)
        var cx = (axes.minX + axes.maxX) / 2
        var cy1 = (axes.minY1 + axes.maxY1) / 2
        var cy2 = (axes.minY2 + axes.maxY2) / 2
        var xStep = niceTickStep(xSpan, 6)
        var y1Step = niceTickStep(y1Span, 6)
        var y2Step = niceTickStep(y2Span, 6)
        var xSnap = snapAxisBounds(cx - xSpan / 2, cx + xSpan / 2, xStep)
        var y1Snap = snapAxisBounds(cy1 - y1Span / 2, cy1 + y1Span / 2, y1Step)
        var y2Snap = snapAxisBounds(cy2 - y2Span / 2, cy2 + y2Span / 2, y2Step)
        return {
            minX: xSnap.min,
            maxX: xSnap.max,
            minY1: y1Snap.min,
            maxY1: y1Snap.max,
            minY2: y2Snap.min,
            maxY2: y2Snap.max,
            xTickStep: xStep,
            yTickStep: y1Step,
            y2TickStep: y2Step
        }
    }

    function resolvePlotAxes(kind, dataRange, plotW, plotH) {
        if (kind === "nyquist")
            return nyquistEqualAspectExtents(ensureNonZeroSpan(dataRange), plotW, plotH)
        return freqPlotAxisExtents(dataRange)
    }

    function plotMetrics(kind) {
        var padL = 56
        var padR = (kind === "bode" || kind === "impedance" || kind === "residuals") ? 48 : 20
        var padT = 28
        var padB = 44
        var cw = plotCanvas.width
        var ch = plotCanvas.height
        return {
            padL: padL,
            padR: padR,
            padT: padT,
            padB: padB,
            w: cw - padL - padR,
            h: ch - padT - padB
        }
    }

    function plotDataRange(kind) {
        var pts = visiblePointsSortedByFreq()
        var overlayPts = visiblePointsSortedByFreq(overlayRows)
        var resPts = kind === "residuals" ? residualPoints() : []
        return collectSeriesRange(kind, pts, overlayPts, resPts)
    }

    function freshPlotViewState() {
        return {
            custom: false,
            minX: 0,
            maxX: 0,
            minY1: 0,
            maxY1: 0,
            minY2: 0,
            maxY2: 0,
            baseAxes: null
        }
    }

    function plotViewState(kind) {
        if (!root._plotViewStates[kind])
            root._plotViewStates[kind] = freshPlotViewState()
        return root._plotViewStates[kind]
    }

    function axesFromViewState(state) {
        return {
            minX: state.minX,
            maxX: state.maxX,
            minY1: state.minY1,
            maxY1: state.maxY1,
            minY2: state.minY2,
            maxY2: state.maxY2,
            xTickStep: niceTickStep(state.maxX - state.minX, 6),
            yTickStep: niceTickStep(state.maxY1 - state.minY1, 6),
            y2TickStep: niceTickStep(state.maxY2 - state.minY2, 6)
        }
    }

    function autoPlotAxes(kind, plotW, plotH) {
        var axes = resolvePlotAxes(kind, plotDataRange(kind), plotW, plotH)
        plotViewState(kind).baseAxes = axes
        return axes
    }

    function currentPlotAxes(kind, plotW, plotH) {
        var state = plotViewState(kind)
        if (state.custom)
            return axesFromViewState(state)
        return autoPlotAxes(kind, plotW, plotH)
    }

    function resetAllPlotViews() {
        root._plotViewStates = {}
        root._plotPanning = false
    }

    function ensurePlotCustomView(kind) {
        var state = plotViewState(kind)
        if (state.custom)
            return
        var m = plotMetrics(kind)
        if (m.w <= 0 || m.h <= 0)
            return
        var axes = currentPlotAxes(kind, m.w, m.h)
        state.minX = axes.minX
        state.maxX = axes.maxX
        state.minY1 = axes.minY1
        state.maxY1 = axes.maxY1
        state.minY2 = axes.minY2
        state.maxY2 = axes.maxY2
        state.custom = true
    }

    function beginPlotPan(mouseX, mouseY) {
        if (!root.hasPlotData)
            return
        var kind = root.tabKind()
        root.ensurePlotCustomView(kind)
        root._plotPanning = true
        root._plotPanLastX = mouseX
        root._plotPanLastY = mouseY
        root.clearNyquistHover()
    }

    function applyPlotPanDelta(kind, dx, dy) {
        if (!root._plotPanning)
            return
        var state = plotViewState(kind)
        if (!state.custom)
            return
        var m = plotMetrics(kind)
        if (m.w <= 0 || m.h <= 0)
            return
        var xSpan = state.maxX - state.minX
        var y1Span = state.maxY1 - state.minY1
        var y2Span = state.maxY2 - state.minY2
        state.minX += -dx / m.w * xSpan
        state.maxX += -dx / m.w * xSpan
        state.minY1 += dy / m.h * y1Span
        state.maxY1 += dy / m.h * y1Span
        state.minY2 += dy / m.h * y2Span
        state.maxY2 += dy / m.h * y2Span
        root.schedulePaint()
    }

    function endPlotPan() {
        root._plotPanning = false
    }

    function screenToPlotData(px, py, padL, padT, w, h, axes) {
        var vx = axes.minX + (px - padL) / w * (axes.maxX - axes.minX)
        var vy = axes.maxY1 - (py - padT) / h * (axes.maxY1 - axes.minY1)
        return { x: vx, y: vy }
    }

    function clampZoomSpan(span, baseSpan) {
        return Math.max(baseSpan * root.plotZoomMinSpanFactor,
                        Math.min(baseSpan * root.plotZoomMaxSpanFactor, span))
    }

    function xViewFromFocus(focusX, relX, span, baseSpan, factor) {
        var newSpan = clampZoomSpan(span * factor, baseSpan)
        return {
            minX: focusX - relX * newSpan,
            maxX: focusX + (1 - relX) * newSpan
        }
    }

    function yViewFromFocus(focusY, relY, span, baseSpan, factor) {
        var newSpan = clampZoomSpan(span * factor, baseSpan)
        return {
            minY: focusY - (1 - relY) * newSpan,
            maxY: focusY + relY * newSpan
        }
    }

    /** Wheel zoom toward cursor; Nyquist keeps equal aspect, other tabs zoom X/Y independently. */
    function applyPlotWheelZoom(localX, localY, angleDeltaY) {
        if (!root.hasPlotData || angleDeltaY === 0)
            return
        var kind = root.tabKind()
        var m = plotMetrics(kind)
        if (m.w <= 0 || m.h <= 0)
            return
        if (localX < m.padL || localX > m.padL + m.w
                || localY < m.padT || localY > m.padT + m.h)
            return

        var axes = currentPlotAxes(kind, m.w, m.h)
        var factor = Math.pow(1.15, -angleDeltaY / 120)
        var relX = (localX - m.padL) / m.w
        var relY = (localY - m.padT) / m.h
        var state = plotViewState(kind)

        if (!state.baseAxes)
            autoPlotAxes(kind, m.w, m.h)
        var base = state.baseAxes

        if (kind === "nyquist") {
            var focus = screenToPlotData(localX, localY, m.padL, m.padT, m.w, m.h, axes)
            var xSpan = (axes.maxX - axes.minX) * factor
            var ySpan = (axes.maxY1 - axes.minY1) * factor
            var dataPerPx = Math.max(xSpan / m.w, ySpan / m.h)
            var halfW = dataPerPx * m.w / 2
            var halfH = dataPerPx * m.h / 2
            if (base) {
                var pw = Math.max(m.w, 1)
                var ph = Math.max(m.h, 1)
                var baseDataPerPx = Math.max((base.maxX - base.minX) / pw,
                                             (base.maxY1 - base.minY1) / ph)
                var targetDataPerPx = Math.max(baseDataPerPx * root.plotZoomMinSpanFactor,
                                               Math.min(baseDataPerPx * root.plotZoomMaxSpanFactor,
                                                        dataPerPx))
                halfW = targetDataPerPx * pw / 2
                halfH = targetDataPerPx * ph / 2
            }
            var view = nyquistViewFromFocus(focus.x, focus.y, relX, relY, halfW, halfH)
            state.minX = view.minX
            state.maxX = view.maxX
            state.minY1 = view.minY
            state.maxY1 = view.maxY
            state.minY2 = view.minY
            state.maxY2 = view.maxY
        } else {
            var focusX = axes.minX + relX * (axes.maxX - axes.minX)
            var focusY1 = axes.maxY1 - relY * (axes.maxY1 - axes.minY1)
            var focusY2 = axes.maxY2 - relY * (axes.maxY2 - axes.minY2)
            var xView = xViewFromFocus(focusX, relX, axes.maxX - axes.minX,
                                     base.maxX - base.minX, factor)
            var y1View = yViewFromFocus(focusY1, relY, axes.maxY1 - axes.minY1,
                                        base.maxY1 - base.minY1, factor)
            var y2View = yViewFromFocus(focusY2, relY, axes.maxY2 - axes.minY2,
                                        base.maxY2 - base.minY2, factor)
            state.minX = xView.minX
            state.maxX = xView.maxX
            state.minY1 = y1View.minY
            state.maxY1 = y1View.maxY
            state.minY2 = y2View.minY
            state.maxY2 = y2View.maxY
        }

        state.custom = true
        root.schedulePaint()
        if (root.showFrequency && kind === "nyquist")
            root.updateNyquistHover(localX, localY)
    }

    function drawUniformGrid(ctx, padL, padT, w, h) {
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
    }

    function drawNyquistGridAndTicks(ctx, padL, padT, w, h, minX, maxX, minY1, maxY1, xTickStep, yTickStep) {
        ctx.strokeStyle = "#E5EAF1"
        ctx.lineWidth = 1
        ctx.fillStyle = "#6B7280"
        ctx.font = "11px sans-serif"

        var xSpan = maxX - minX
        var ySpan = maxY1 - minY1
        if (xSpan <= 0 || ySpan <= 0)
            return

        if (xTickStep > 0) {
            var xStart = Math.ceil(minX / xTickStep - 1e-9) * xTickStep
            ctx.textAlign = "center"
            ctx.textBaseline = "top"
            for (var xv = xStart; xv <= maxX + xTickStep * 0.001; xv += xTickStep) {
                var px = padL + (xv - minX) / xSpan * w
                ctx.beginPath()
                ctx.moveTo(px, padT)
                ctx.lineTo(px, padT + h)
                ctx.stroke()
                ctx.fillText(formatAxisTick(xv), px, padT + h + 4)
            }
        }

        if (yTickStep > 0) {
            var yStart = Math.ceil(minY1 / yTickStep - 1e-9) * yTickStep
            ctx.textAlign = "right"
            ctx.textBaseline = "middle"
            for (var yv = yStart; yv <= maxY1 + yTickStep * 0.001; yv += yTickStep) {
                var py = padT + (maxY1 - yv) / ySpan * h
                ctx.beginPath()
                ctx.moveTo(padL, py)
                ctx.lineTo(padL + w, py)
                ctx.stroke()
                ctx.fillText(formatAxisTick(yv), padL - 6, py)
            }
        }
    }

    function drawDualAxisGridAndTicks(ctx, padL, padT, w, h, padR, axes) {
        ctx.strokeStyle = "#E5EAF1"
        ctx.lineWidth = 1
        ctx.fillStyle = "#6B7280"
        ctx.font = "11px sans-serif"

        var minX = axes.minX
        var maxX = axes.maxX
        var minY1 = axes.minY1
        var maxY1 = axes.maxY1
        var minY2 = axes.minY2
        var maxY2 = axes.maxY2
        var xTickStep = axes.xTickStep
        var yTickStep = axes.yTickStep
        var y2TickStep = axes.y2TickStep || axes.yTickStep
        var xSpan = maxX - minX
        var y1Span = maxY1 - minY1
        var y2Span = maxY2 - minY2
        if (xSpan <= 0 || y1Span <= 0)
            return

        if (xTickStep > 0) {
            var xStart = Math.ceil(minX / xTickStep - 1e-9) * xTickStep
            ctx.textAlign = "center"
            ctx.textBaseline = "top"
            for (var xv = xStart; xv <= maxX + xTickStep * 0.001; xv += xTickStep) {
                var px = padL + (xv - minX) / xSpan * w
                ctx.beginPath()
                ctx.moveTo(px, padT)
                ctx.lineTo(px, padT + h)
                ctx.stroke()
                ctx.fillText(formatAxisTick(xv), px, padT + h + 4)
            }
        }

        if (yTickStep > 0) {
            var yStart = Math.ceil(minY1 / yTickStep - 1e-9) * yTickStep
            ctx.textAlign = "right"
            ctx.textBaseline = "middle"
            for (var yv = yStart; yv <= maxY1 + yTickStep * 0.001; yv += yTickStep) {
                var py = padT + (maxY1 - yv) / y1Span * h
                ctx.beginPath()
                ctx.moveTo(padL, py)
                ctx.lineTo(padL + w, py)
                ctx.stroke()
                ctx.fillText(formatAxisTick(yv), padL - 6, py)
            }
        }

        if (y2Span > 0 && y2TickStep > 0) {
            var y2Start = Math.ceil(minY2 / y2TickStep - 1e-9) * y2TickStep
            ctx.textAlign = "left"
            ctx.textBaseline = "middle"
            for (var y2v = y2Start; y2v <= maxY2 + y2TickStep * 0.001; y2v += y2TickStep) {
                var py2 = padT + (maxY2 - y2v) / y2Span * h
                ctx.fillText(formatAxisTick(y2v), padL + w + 6, py2)
            }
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
        var metrics = plotMetrics(kind)
        var padL = metrics.padL
        var padR = metrics.padR
        var padT = metrics.padT
        var padB = metrics.padB
        var w = metrics.w
        var h = metrics.h
        if (w <= 0 || h <= 0) {
            root._inPaint = false
            return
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
            drawUniformGrid(ctx, padL, padT, w, h)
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
        var axes = currentPlotAxes(kind, w, h)
        var minX = axes.minX
        var maxX = axes.maxX
        var minY1 = axes.minY1
        var maxY1 = axes.maxY1
        var minY2 = axes.minY2
        var maxY2 = axes.maxY2
        if (kind === "nyquist")
            drawNyquistGridAndTicks(ctx, padL, padT, w, h, minX, maxX, minY1, maxY1,
                                    axes.xTickStep, axes.yTickStep)
        else
            drawDualAxisGridAndTicks(ctx, padL, padT, w, h, padR, axes)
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

    function formatFrequencyHz(freq) {
        var n = Number(freq)
        if (!isFinite(n))
            return "—"
        if (n === 0)
            return "0 Hz"
        var exp = Math.floor(Math.log10(Math.abs(n)))
        var scale = Math.pow(10, 3 - exp)
        return (Math.round(n * scale) / scale).toString() + " Hz"
    }

    /** Screen positions of Nyquist data points — shared by hover hit-test. */
    function nyquistScreenPoints() {
        if (!root.hasPlotData || root.tabKind() !== "nyquist")
            return []
        var m = plotMetrics("nyquist")
        if (m.w <= 0 || m.h <= 0)
            return []
        var pts = visiblePointsSortedByFreq()
        if (!pts.length)
            return []
        var axes = currentPlotAxes("nyquist", m.w, m.h)
        var xy = seriesXY(pts, "nyquist", false, m.padL, m.w, m.padT, m.h,
                           axes.minX, axes.maxX, axes.minY1, axes.maxY1, axes.minY2, axes.maxY2, false)
        var out = []
        for (var i = 0; i < pts.length && i < xy.xs.length; ++i) {
            out.push({
                sx: xy.xs[i],
                sy: xy.ys[i],
                freq: pts[i].freq
            })
        }
        return out
    }

    function clearNyquistHover() {
        root._hoveredFreqText = ""
    }

    function updateNyquistHover(localX, localY) {
        if (!root.showFrequency || root.tabKind() !== "nyquist" || !root.hasPlotData) {
            root.clearNyquistHover()
            return
        }
        var points = nyquistScreenPoints()
        var best = -1
        var bestD2 = root.nyquistHitRadius * root.nyquistHitRadius
        for (var i = 0; i < points.length; ++i) {
            var dx = localX - points[i].sx
            var dy = localY - points[i].sy
            var d2 = dx * dx + dy * dy
            if (d2 < bestD2) {
                bestD2 = d2
                best = i
            }
        }
        if (best < 0) {
            root.clearNyquistHover()
            return
        }
        root._hoveredFreqText = root.formatFrequencyHz(points[best].freq)
        root._hoverTooltipX = localX + 14
        root._hoverTooltipY = localY - 30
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
            id: plotArea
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
                    function onRowsChanged() {
                        root.resetAllPlotViews()
                        root.clearNyquistHover()
                        root.schedulePaint()
                    }
                    function onOverlayRowsChanged() {
                        root.resetAllPlotViews()
                        root.schedulePaint()
                    }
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
                    function onCurrentTabIndexChanged() {
                        root.endPlotPan()
                        root.clearNyquistHover()
                        root.schedulePaint()
                    }
                    function onUseAdmittanceChanged() {
                        root.resetAllPlotViews()
                        root.schedulePaint()
                    }
                    function onShowLegendChanged() { root.schedulePaint() }
                    function onShowFrequencyChanged() { root.clearNyquistHover() }
                }
            }

            MouseArea {
                id: plotMouse
                anchors.fill: plotCanvas
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton
                enabled: root.hasPlotData
                cursorShape: root._plotPanning ? Qt.ClosedHandCursor
                                               : (containsMouse ? Qt.OpenHandCursor : Qt.ArrowCursor)
                onPressed: function(mouse) {
                    if (mouse.button === Qt.LeftButton) {
                        root.beginPlotPan(mouse.x, mouse.y)
                        mouse.accepted = true
                    }
                }
                onPositionChanged: function(mouse) {
                    if (root._plotPanning) {
                        var dx = mouse.x - root._plotPanLastX
                        var dy = mouse.y - root._plotPanLastY
                        root._plotPanLastX = mouse.x
                        root._plotPanLastY = mouse.y
                        root.applyPlotPanDelta(root.tabKind(), dx, dy)
                        mouse.accepted = true
                        return
                    }
                    if (root.showFrequency && root.tabKind() === "nyquist")
                        root.updateNyquistHover(mouse.x, mouse.y)
                }
                onReleased: function(mouse) {
                    if (mouse.button === Qt.LeftButton)
                        root.endPlotPan()
                }
                onCanceled: root.endPlotPan()
                onExited: {
                    root.endPlotPan()
                    root.clearNyquistHover()
                }
                onWheel: function(wheel) {
                    root.applyPlotWheelZoom(wheel.x, wheel.y, wheel.angleDelta.y)
                    wheel.accepted = true
                }
            }

            Rectangle {
                id: freqHoverTip
                visible: root._hoveredFreqText.length > 0
                z: 2
                width: freqHoverLabel.implicitWidth + 12
                height: freqHoverLabel.implicitHeight + 8
                x: Math.min(Math.max(4, root._hoverTooltipX), plotArea.width - width - 4)
                y: Math.min(Math.max(4, root._hoverTooltipY), plotArea.height - height - 4)
                radius: 4
                color: "#F8FAFC"
                border.color: "#C5D0DC"
                border.width: 1
                opacity: 0.96

                Label {
                    id: freqHoverLabel
                    anchors.centerIn: parent
                    text: root._hoveredFreqText
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontSizeSmall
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
