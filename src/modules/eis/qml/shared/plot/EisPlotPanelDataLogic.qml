import QtQuick

QtObject {
    id: dataLogic

    /** @see EisPlotPanel root */
    required property var panel

    function schedulePaint() {
        if (panel.suspendPaint || !panel.hasPlotData)
            return
        // Throttle to the next frame. restart() behaved like a debounce: every
        // mouse-move postponed painting again, which made pan/zoom lag behind.
        if (!panel.paintCoalesceTimer.running)
            panel.paintCoalesceTimer.start()
    }

    function tabKind() {
        if (panel.currentTabIndex === 0)
            return "nyquist"
        if (panel.currentTabIndex === 1)
            return "bode"
        if (panel.includeResidualsTab && panel.currentTabIndex === 3)
            return "residuals"
        if (panel.currentTabIndex === 2)
            return "impedance"
        return "nyquist"
    }

    function residualPoints() {
        var data = visiblePointsSortedByFreq(panel.rows)
        var fit = visiblePointsSortedByFreq(panel.overlayRows)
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
            // DearEIS plots normalized complex residuals as percentages.
            var denom = Math.max(1e-300, Number(df.mod || 0))
            var dr = (Number(df.re || 0) - Number(ff.re || 0)) / denom * 100
            // negIm stores -Im(Z), hence the reversed subtraction for Im(Z).
            var di = (Number(ff.negIm || 0) - Number(df.negIm || 0)) / denom * 100
            out.push({
                freq: df.freq,
                resRe: dr,
                resIm: di,
                resMod: dr
            })
        }
        return out
    }

    function enrichSpectrumRow(row) {
        if (!row)
            return row
        var r = panel.plotRow(row)
        var re = Number(r.re || 0)
        var im = -Number(r.negIm || 0)
        var mod = Number(r.mod || 0)
        if (!(mod > 0) && (re !== 0 || im !== 0))
            mod = Math.sqrt(re * re + im * im)
        var negPhase = Number(r.negPhase || 0)
        if (!isFinite(negPhase) && (re !== 0 || im !== 0))
            negPhase = -Math.atan2(im, re) * 180 / Math.PI
        return {
            freq: r.freq,
            re: re,
            negIm: -im,
            mod: mod,
            negPhase: negPhase,
            hidden: r.hidden,
            index: r.index,
            resRe: r.resRe,
            resIm: r.resIm,
            resMod: r.resMod
        }
    }

    function visiblePointsSortedByFreq(sourceRows) {
        var pts = []
        var src = sourceRows !== undefined ? sourceRows : panel.rows
        if (!src)
            return pts
        for (var i = 0; i < src.length; ++i) {
            if (!src[i].hidden)
                pts.push(enrichSpectrumRow(src[i]))
        }
        pts.sort(function(a, b) {
            return Number(a.freq || 0) - Number(b.freq || 0)
        })
        var cap = panel.maxPlotPoints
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
        if (!panel.hasPlotData || tabKind() !== "nyquist")
            return []
        var m = panel.axisLogic.plotMetrics("nyquist")
        if (m.w <= 0 || m.h <= 0)
            return []
        var pts = visiblePointsSortedByFreq()
        if (!pts.length)
            return []
        var axes = panel.axisLogic.currentPlotAxes("nyquist", m.w, m.h)
        var xy = panel.paintLogic.seriesXY(pts, "nyquist", false, m.padL, m.w, m.padT, m.h,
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
        panel._hoveredFreqText = ""
    }

    function updateNyquistHover(localX, localY) {
        if (!panel.showFrequency || tabKind() !== "nyquist" || !panel.hasPlotData) {
            clearNyquistHover()
            return
        }
        var points = nyquistScreenPoints()
        var best = -1
        var bestD2 = panel.nyquistHitRadius * panel.nyquistHitRadius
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
            clearNyquistHover()
            return
        }
        panel._hoveredFreqText = formatFrequencyHz(points[best].freq)
        panel._hoverTooltipX = localX + 14
        panel._hoverTooltipY = localY - 30
    }
}
