import QtQuick

QtObject {
    id: axisLogic

    /** @see EisPlotPanel root */
    required property var panel

    function extendPlotRange(series, kind, residualMode) {
        var minX = 1e99, maxX = -1e99, minY1 = 1e99, maxY1 = -1e99, minY2 = 1e99, maxY2 = -1e99
        for (var i = 0; i < series.length; ++i) {
            var px, py1, py2
            if (residualMode) {
                px = panel.dataLogic.safeLog10(series[i].freq)
                py1 = Number(series[i].resRe || 0)
                py2 = Number(series[i].resIm || 0)
            } else if (kind === "bode") {
                px = panel.dataLogic.safeLog10(series[i].freq)
                py1 = panel.dataLogic.safeLog10(series[i].mod)
                py2 = Number(series[i].negPhase || 0)
            } else if (kind === "impedance") {
                px = panel.dataLogic.safeLog10(series[i].freq)
                py1 = Number(series[i].re || 0)
                py2 = Number(series[i].negIm || 0)
            } else {
                px = Number(series[i].re || 0)
                py1 = Number(series[i].negIm || 0)
                py2 = py1
            }
            // A single NaN/Infinity must not poison all axis limits. Canvas can
            // otherwise receive non-finite coordinates and block the GUI thread.
            if (!isFinite(px) || !isFinite(py1) || !isFinite(py2))
                continue
            minX = Math.min(minX, px)
            maxX = Math.max(maxX, px)
            minY1 = Math.min(minY1, py1)
            maxY1 = Math.max(maxY1, py1)
            minY2 = Math.min(minY2, py2)
            maxY2 = Math.max(maxY2, py2)
        }
        return { minX: minX, maxX: maxX, minY1: minY1, maxY1: maxY1, minY2: minY2, maxY2: maxY2 }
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
        if (av >= 1e6 || av < 1e-4)
            return v.toExponential(2)
        // DearPyGui keeps ordinary Nyquist/real/imaginary ticks in decimal
        // notation (for example 1000, 1500, 2500).
        return String(Number(v.toPrecision(6)))
    }

    function formatLogAxisTick(logValue) {
        var value = Math.pow(10, Number(logValue))
        if (!isFinite(value) || value <= 0)
            return ""
        if (value >= 1000 || value < 0.01)
            return value.toExponential(0)
        if (value >= 1)
            return String(Math.round(value * 100) / 100)
        return String(Number(value.toPrecision(2)))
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

    function freqPlotAxisExtents(kind, dataRange) {
        var axes = ensureNonZeroSpan(dataRange)
        // DearEIS rounds logarithmic frequency limits to 0.1 decade and adds
        // another 0.1 decade on both sides.
        var decadeMargin = 0.1
        var minX = Math.floor(axes.minX / decadeMargin) * decadeMargin - decadeMargin
        var maxX = Math.ceil(axes.maxX / decadeMargin) * decadeMargin + decadeMargin
        var minY1, maxY1, minY2, maxY2

        if (kind === "bode") {
            minY1 = Math.floor(axes.minY1 / decadeMargin) * decadeMargin - decadeMargin
            maxY1 = Math.ceil(axes.maxY1 / decadeMargin) * decadeMargin + decadeMargin
            if (maxY1 - minY1 < 1) {
                minY1 = Math.floor(minY1)
                maxY1 = Math.ceil(maxY1)
            }
            minY2 = Math.floor(axes.minY2 / 5) * 5 - 5
            maxY2 = Math.ceil(axes.maxY2 / 5) * 5 + 5
        } else if (kind === "impedance") {
            var realMargin = Math.abs(axes.maxY1 - axes.minY1) * 0.05
            var imagMargin = Math.abs(axes.maxY2 - axes.minY2) * 0.05
            minY1 = axes.minY1 - realMargin
            maxY1 = axes.maxY1 + realMargin
            minY2 = axes.minY2 - imagMargin
            maxY2 = axes.maxY2 + imagMargin
        } else {
            var y1Margin = Math.abs(axes.maxY1 - axes.minY1) * 0.08
            var y2Margin = Math.abs(axes.maxY2 - axes.minY2) * 0.08
            minY1 = axes.minY1 - y1Margin
            maxY1 = axes.maxY1 + y1Margin
            minY2 = axes.minY2 - y2Margin
            maxY2 = axes.maxY2 + y2Margin
        }

        var xStep = (maxX - minX) >= 1 ? 1 : niceTickStep(maxX - minX, 6)
        var y1Step = kind === "bode"
                     ? ((maxY1 - minY1) >= 1 ? 1 : niceTickStep(maxY1 - minY1, 6))
                     : niceTickStep(maxY1 - minY1, 6)
        var y2Step = kind === "bode" ? 5 : niceTickStep(maxY2 - minY2, 6)
        return {
            minX: minX,
            maxX: maxX,
            minY1: minY1,
            maxY1: maxY1,
            minY2: minY2,
            maxY2: maxY2,
            xTickStep: xStep,
            yTickStep: y1Step,
            y2TickStep: y2Step
        }
    }

    function resolvePlotAxes(kind, dataRange, plotW, plotH) {
        if (kind === "nyquist")
            return nyquistEqualAspectExtents(ensureNonZeroSpan(dataRange), plotW, plotH)
        return freqPlotAxisExtents(kind, dataRange)
    }

    function plotMetrics(kind) {
        var padL = 56
        var padR = (kind === "bode" || kind === "impedance" || kind === "residuals") ? 48 : 20
        var padT = 28
        var padB = 44
        var cw = panel.plotCanvas.width
        var ch = panel.plotCanvas.height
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
        var pts = panel.showDataSeries ? panel.dataLogic.visiblePointsSortedByFreq() : []
        var overlayPts = panel.dataLogic.visiblePointsSortedByFreq(panel.overlayRows)
        var resPts = kind === "residuals" ? panel.dataLogic.residualPoints() : []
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
        if (!panel._plotViewStates[kind])
            panel._plotViewStates[kind] = freshPlotViewState()
        return panel._plotViewStates[kind]
    }

    function axesFromViewState(state, kind) {
        var xSpan = state.maxX - state.minX
        var y1Span = state.maxY1 - state.minY1
        var y2Span = state.maxY2 - state.minY2
        return {
            minX: state.minX,
            maxX: state.maxX,
            minY1: state.minY1,
            maxY1: state.maxY1,
            minY2: state.minY2,
            maxY2: state.maxY2,
            // Nyquist is linear: using a fixed 1-ohm step after panning can
            // create thousands of grid lines and stall Canvas painting.
            xTickStep: kind === "nyquist"
                       ? niceTickStep(xSpan, 6)
                       : (xSpan >= 1 ? 1 : niceTickStep(xSpan, 6)),
            yTickStep: kind === "bode" && y1Span >= 1
                       ? 1 : niceTickStep(y1Span, 6),
            y2TickStep: kind === "bode" ? 5 : niceTickStep(y2Span, 6)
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
            return axesFromViewState(state, kind)
        return autoPlotAxes(kind, plotW, plotH)
    }

    function resetAllPlotViews() {
        panel._plotViewStates = {}
        panel._plotPanning = false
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
        if (!panel.hasPlotData)
            return
        var kind = panel.dataLogic.tabKind()
        ensurePlotCustomView(kind)
        panel._plotPanning = true
        panel._plotPanLastX = mouseX
        panel._plotPanLastY = mouseY
        panel.dataLogic.clearNyquistHover()
    }

    function applyPlotPanDelta(kind, dx, dy) {
        if (!panel._plotPanning)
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
        panel.dataLogic.schedulePaint()
    }

    function endPlotPan() {
        panel._plotPanning = false
        panel.dataLogic.schedulePaint()
    }

    function screenToPlotData(px, py, padL, padT, w, h, axes) {
        var vx = axes.minX + (px - padL) / w * (axes.maxX - axes.minX)
        var vy = axes.maxY1 - (py - padT) / h * (axes.maxY1 - axes.minY1)
        return { x: vx, y: vy }
    }

    function clampZoomSpan(span, baseSpan) {
        return Math.max(baseSpan * panel.plotZoomMinSpanFactor,
                        Math.min(baseSpan * panel.plotZoomMaxSpanFactor, span))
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
        if (!panel.hasPlotData || angleDeltaY === 0)
            return
        var kind = panel.dataLogic.tabKind()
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
                var targetDataPerPx = Math.max(baseDataPerPx * panel.plotZoomMinSpanFactor,
                                               Math.min(baseDataPerPx * panel.plotZoomMaxSpanFactor,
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
        panel.dataLogic.schedulePaint()
        if (panel.showFrequency && kind === "nyquist")
            panel.dataLogic.updateNyquistHover(localX, localY)
    }
}
