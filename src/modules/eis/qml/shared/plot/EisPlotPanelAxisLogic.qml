import QtQuick

QtObject {
    id: axisLogic

    /** @see EisPlotPanel root */
    required property var panel

    function isValidPlotFrequency(freq) {
        var f = Number(freq)
        return isFinite(f) && f > 0 && f < 1e12
    }

    function simulationSettingsXRange() {
        var fmin = Number(panel.overlayFreqMinHz)
        var fmax = Number(panel.overlayFreqMaxHz)
        if (!isFinite(fmin) || !isFinite(fmax) || fmin <= 0 || fmax <= fmin)
            return null
        return {
            minX: panel.dataLogic.safeLog10(fmin),
            maxX: panel.dataLogic.safeLog10(fmax)
        }
    }

    function mergeAxisField(a, b, pickMin) {
        var av = (a !== undefined && isFinite(a)) ? a : undefined
        var bv = (b !== undefined && isFinite(b)) ? b : undefined
        if (av === undefined)
            return bv
        if (bv === undefined)
            return av
        return pickMin ? Math.min(av, bv) : Math.max(av, bv)
    }

    function extendPlotRangeFreq(series, kind, residualMode) {
        var minX = 1e99, maxX = -1e99
        for (var i = 0; i < series.length; ++i) {
            var px
            if (residualMode) {
                if (!isValidPlotFrequency(series[i].freq))
                    continue
                px = panel.dataLogic.safeLog10(series[i].freq)
            } else if (kind === "bode" || kind === "impedance") {
                if (!isValidPlotFrequency(series[i].freq))
                    continue
                px = panel.dataLogic.safeLog10(series[i].freq)
            } else {
                px = Number(series[i].re || 0)
            }
            if (!isFinite(px))
                continue
            minX = Math.min(minX, px)
            maxX = Math.max(maxX, px)
        }
        return { minX: minX, maxX: maxX }
    }

    function extendPlotRange(series, kind, residualMode) {
        var minX = 1e99, maxX = -1e99, minY1 = 1e99, maxY1 = -1e99, minY2 = 1e99, maxY2 = -1e99
        for (var i = 0; i < series.length; ++i) {
            var px, py1, py2
            if (residualMode) {
                if (!isValidPlotFrequency(series[i].freq))
                    continue
                px = panel.dataLogic.safeLog10(series[i].freq)
                py1 = Number(series[i].resRe || 0)
                py2 = Number(series[i].resIm || 0)
            } else if (kind === "bode") {
                if (!isValidPlotFrequency(series[i].freq))
                    continue
                var reB = Number(series[i].re || 0)
                var imB = -Number(series[i].negIm || 0)
                var modVal = Number(series[i].mod || 0)
                if (!(modVal > 0) && (reB !== 0 || imB !== 0))
                    modVal = Math.sqrt(reB * reB + imB * imB)
                if (!(modVal > 0))
                    continue
                px = panel.dataLogic.safeLog10(series[i].freq)
                py1 = Math.log10(modVal)
                py2 = Number(series[i].negPhase || 0)
            } else if (kind === "impedance") {
                if (!isValidPlotFrequency(series[i].freq))
                    continue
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
        if (!b || (b.minX > 1e90 && b.minY1 > 1e90))
            return a
        if (!a || (a.minX > 1e90 && a.minY1 > 1e90))
            return b
        return {
            minX: mergeAxisField(a.minX, b.minX, true),
            maxX: mergeAxisField(a.maxX, b.maxX, false),
            minY1: mergeAxisField(a.minY1, b.minY1, true),
            maxY1: mergeAxisField(a.maxY1, b.maxY1, false),
            minY2: mergeAxisField(a.minY2, b.minY2, true),
            maxY2: mergeAxisField(a.maxY2, b.maxY2, false)
        }
    }

    function emptyPlotRange() {
        return { minX: 1e99, maxX: -1e99, minY1: 1e99, maxY1: -1e99, minY2: 1e99, maxY2: -1e99 }
    }

    function collectSeriesRange(kind, pts, overlayPts, overlayMarkerPts, resPts) {
        if (panel.overlayDrivesYAxis && (kind === "bode" || kind === "impedance")
                && (overlayPts.length > 0 || overlayMarkerPts.length > 0)) {
            // DearEIS simulation plots: X follows configured simulation frequency
            // range; Y follows simulated curves only (measured data may span other
            // decades and must not compress Mod/Phase or Re/Im axes).
            var settingsX = simulationSettingsXRange()
            var xRange = settingsX ? settingsX : emptyPlotRange()
            if (!settingsX) {
                if (overlayMarkerPts.length)
                    xRange = mergePlotRange(xRange, extendPlotRangeFreq(overlayMarkerPts, kind, false))
                if (overlayPts.length)
                    xRange = mergePlotRange(xRange, extendPlotRangeFreq(overlayPts, kind, false))
            }

            var yRange = emptyPlotRange()
            if (overlayMarkerPts.length)
                yRange = mergePlotRange(yRange, extendPlotRange(overlayMarkerPts, kind, false))
            if (overlayPts.length)
                yRange = mergePlotRange(yRange, extendPlotRange(overlayPts, kind, false))

            return {
                minX: xRange.minX,
                maxX: xRange.maxX,
                minY1: yRange.minY1,
                maxY1: yRange.maxY1,
                minY2: yRange.minY2,
                maxY2: yRange.maxY2
            }
        }

        var r = emptyPlotRange()
        if (kind === "residuals") {
            if (resPts.length)
                r = extendPlotRange(resPts, kind, true)
        } else {
            if (pts.length)
                r = mergePlotRange(r, extendPlotRange(pts, kind, false))
            if (overlayMarkerPts.length)
                r = mergePlotRange(r, extendPlotRange(overlayMarkerPts, kind, false))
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
        if (!isFinite(minX) || !isFinite(maxX) || minX > 1e90) {
            minX = -2
            maxX = 5
        }
        if (!isFinite(minY1) || !isFinite(maxY1) || minY1 > 1e90) {
            minY1 = 0
            maxY1 = 1
        }
        if (!isFinite(minY2) || !isFinite(maxY2) || minY2 > 1e90) {
            minY2 = -45
            maxY2 = 45
        }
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

    function formatLogAxisTick(logValue, kind) {
        var value = Math.pow(10, Number(logValue))
        if (!isFinite(value) || value <= 0)
            return ""
        // Bode |Z| ticks: use one decimal in exponential form to avoid duplicate "1e+3".
        if (kind === "bode")
            return value.toExponential(1)
        if (value >= 1000 || value < 0.01)
            return value.toExponential(0)
        if (value >= 1)
            return String(Math.round(value * 100) / 100)
        return String(Number(value.toPrecision(2)))
    }

    /** DearEIS bode.py axis limits on linear |Z| (ohm), returned as log10(Mod) coords. */
    function bodeModAxisExtents(logMinRaw, logMaxRaw) {
        var linMin = Math.pow(10, logMinRaw)
        var linMax = Math.pow(10, logMaxRaw)
        if (!isFinite(linMin) || linMin <= 0)
            linMin = 1e-12
        if (!isFinite(linMax) || linMax <= linMin)
            linMax = linMin * 10.0

        var dy = 0.1
        var logMin = Math.log10(linMin)
        var logMax = Math.log10(linMax)
        linMin = Math.pow(10, Math.floor(logMin / dy) * dy - dy)
        linMax = Math.pow(10, Math.ceil(logMax / dy) * dy + dy)

        logMin = Math.log10(Math.max(linMin, 1e-12))
        logMax = Math.log10(Math.max(linMax, linMin * 1.001))
        if (logMax - logMin < 1) {
            linMin = Math.pow(10, Math.floor(logMin))
            linMax = Math.pow(10, Math.ceil(logMax))
            if (logMax - Math.log10(linMin) < 1)
                linMax = linMin * 10.0
        }

        return {
            minY1: Math.log10(Math.max(linMin, 1e-12)),
            maxY1: Math.log10(Math.max(linMax, linMin * 1.001))
        }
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
            var bodeY = bodeModAxisExtents(axes.minY1, axes.maxY1)
            minY1 = bodeY.minY1
            maxY1 = bodeY.maxY1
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
        var y1LogSpan = maxY1 - minY1
        var y1Step = kind === "bode"
                     ? (y1LogSpan >= 2 ? 1 : 1)
                     : niceTickStep(y1LogSpan, 6)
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
        var overlayMarkerPts = panel.dataLogic.visiblePointsSortedByFreq(panel.overlayMarkerRows)
        var resPts = kind === "residuals" ? panel.dataLogic.residualPoints() : []
        return collectSeriesRange(kind, pts, overlayPts, overlayMarkerPts, resPts)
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
            yTickStep: kind === "bode" ? 1 : niceTickStep(y1Span, 6),
            y2TickStep: kind === "bode" ? 5 : niceTickStep(y2Span, 6)
        }
    }

    function autoPlotAxes(kind, plotW, plotH) {
        var axes = resolvePlotAxes(kind, plotDataRange(kind), plotW, plotH)
        plotViewState(kind).baseAxes = axes
        return axes
    }

    function axesAreFinite(axes) {
        return axes
            && isFinite(axes.minX) && isFinite(axes.maxX)
            && isFinite(axes.minY1) && isFinite(axes.maxY1)
            && isFinite(axes.minY2) && isFinite(axes.maxY2)
            && axes.maxX > axes.minX
            && axes.maxY1 > axes.minY1
            && axes.maxY2 > axes.minY2
    }

    function currentPlotAxes(kind, plotW, plotH) {
        var state = plotViewState(kind)
        if (state.custom) {
            var customAxes = axesFromViewState(state, kind)
            if (axesAreFinite(customAxes))
                return customAxes
            state.custom = false
        }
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
