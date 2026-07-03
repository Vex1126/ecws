import QtQuick
import qtbase

QtObject {
    id: paintLogic

    /** @see EisPlotPanel root */
    required property var panel

    function drawSeriesXY(ctx, xs, ys, strokeColor, fillColor, drawLine, hollowMarkers) {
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
            if (hollowMarkers) {
                ctx.fillStyle = "#FFFFFF"
                ctx.fill()
                ctx.strokeStyle = strokeColor
                ctx.lineWidth = 1.6
                ctx.stroke()
            } else {
                ctx.fillStyle = fillColor
                ctx.fill()
            }
        }
    }

    function drawUniformGrid(ctx, padL, padT, w, h) {
        ctx.strokeStyle = "#B8C4D2"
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
        ctx.strokeStyle = "#B8C4D2"
        ctx.lineWidth = 1
        ctx.fillStyle = "#6B7280"
        ctx.font = "11px sans-serif"

        var xSpan = maxX - minX
        var ySpan = maxY1 - minY1
        if (!isFinite(minX) || !isFinite(maxX) || !isFinite(minY1) || !isFinite(maxY1)
                || !isFinite(xTickStep) || !isFinite(yTickStep)
                || xSpan <= 0 || ySpan <= 0)
            return

        if (xTickStep > 0) {
            var xStart = Math.ceil(minX / xTickStep - 1e-9) * xTickStep
            ctx.textAlign = "center"
            ctx.textBaseline = "top"
            for (var xv = xStart, xi = 0;
                 xv <= maxX + xTickStep * 0.001 && xi < 200;
                 xv += xTickStep, ++xi) {
                var px = padL + (xv - minX) / xSpan * w
                ctx.beginPath()
                ctx.moveTo(px, padT)
                ctx.lineTo(px, padT + h)
                ctx.stroke()
                ctx.fillText(panel.axisLogic.formatAxisTick(xv), px, padT + h + 4)
            }
        }

        if (yTickStep > 0) {
            var yStart = Math.ceil(minY1 / yTickStep - 1e-9) * yTickStep
            ctx.textAlign = "right"
            ctx.textBaseline = "middle"
            for (var yv = yStart, yi = 0;
                 yv <= maxY1 + yTickStep * 0.001 && yi < 200;
                 yv += yTickStep, ++yi) {
                var py = padT + (maxY1 - yv) / ySpan * h
                ctx.beginPath()
                ctx.moveTo(padL, py)
                ctx.lineTo(padL + w, py)
                ctx.stroke()
                ctx.fillText(panel.axisLogic.formatAxisTick(yv), padL - 6, py)
            }
        }
    }

    function drawDualAxisGridAndTicks(ctx, padL, padT, w, h, padR, axes, kind) {
        ctx.strokeStyle = "#B8C4D2"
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
        if (!isFinite(minX) || !isFinite(maxX) || !isFinite(minY1) || !isFinite(maxY1)
                || !isFinite(minY2) || !isFinite(maxY2)
                || !isFinite(xTickStep) || !isFinite(yTickStep) || !isFinite(y2TickStep)
                || xSpan <= 0 || y1Span <= 0)
            return

        if (xTickStep > 0) {
            var xStart = Math.ceil(minX / xTickStep - 1e-9) * xTickStep
            ctx.textAlign = "center"
            ctx.textBaseline = "top"
            for (var xv = xStart, xi = 0;
                 xv <= maxX + xTickStep * 0.001 && xi < 200;
                 xv += xTickStep, ++xi) {
                var px = padL + (xv - minX) / xSpan * w
                ctx.beginPath()
                ctx.moveTo(px, padT)
                ctx.lineTo(px, padT + h)
                ctx.stroke()
                ctx.fillText(panel.axisLogic.formatLogAxisTick(xv), px, padT + h + 4)
            }
        }

        if (yTickStep > 0) {
            var yStart = Math.ceil(minY1 / yTickStep - 1e-9) * yTickStep
            ctx.textAlign = "right"
            ctx.textBaseline = "middle"
            for (var yv = yStart, yi = 0;
                 yv <= maxY1 + yTickStep * 0.001 && yi < 200;
                 yv += yTickStep, ++yi) {
                var py = padT + (maxY1 - yv) / y1Span * h
                ctx.beginPath()
                ctx.moveTo(padL, py)
                ctx.lineTo(padL + w, py)
                ctx.stroke()
                ctx.fillText(kind === "bode"
                             ? panel.axisLogic.formatLogAxisTick(yv)
                             : panel.axisLogic.formatAxisTick(yv), padL - 6, py)
            }
        }

        if (y2Span > 0 && y2TickStep > 0) {
            var y2Start = Math.ceil(minY2 / y2TickStep - 1e-9) * y2TickStep
            ctx.textAlign = "left"
            ctx.textBaseline = "middle"
            for (var y2v = y2Start, y2i = 0;
                 y2v <= maxY2 + y2TickStep * 0.001 && y2i < 200;
                 y2v += y2TickStep, ++y2i) {
                var py2 = padT + (maxY2 - y2v) / y2Span * h
                ctx.fillText(panel.axisLogic.formatAxisTick(y2v), padL + w + 6, py2)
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
                vx = panel.dataLogic.safeLog10(series[i].freq)
                vy = useY2 ? Number(series[i].resIm || 0) : Number(series[i].resRe || 0)
            } else if (kind === "bode") {
                vx = panel.dataLogic.safeLog10(series[i].freq)
                vy = useY2 ? Number(series[i].negPhase || 0)
                           : panel.dataLogic.safeLog10(series[i].mod)
            } else if (kind === "impedance") {
                vx = panel.dataLogic.safeLog10(series[i].freq)
                vy = useY2 ? Number(series[i].negIm || 0) : Number(series[i].re || 0)
            } else {
                vx = Number(series[i].re || 0)
                vy = Number(series[i].negIm || 0)
            }
            if (!isFinite(vx) || !isFinite(vy))
                continue
            var screenX = padL + (vx - minX) / xSpan * w
            var screenY = useY2
                          ? padT + (maxY2 - vy) / y2Span * h
                          : padT + (maxY1 - vy) / y1Span * h
            if (!isFinite(screenX) || !isFinite(screenY))
                continue
            xs.push(screenX)
            if (useY2)
                ys.push(screenY)
            else
                ys.push(screenY)
        }
        return { xs: xs, ys: ys }
    }

    function legendItemsForKind(kind, overlayPts) {
        var items = []
        if (kind === "nyquist") {
            if (panel.showDataSeries)
                items.push({ color: "#1996C6", label: qsTr("数据") })
            if (overlayPts.length > 0)
                items.push({ color: panel.fittingMode ? "#C2185B" : "#C76A34",
                             label: panel.overlayLegend })
        } else if (kind === "bode") {
            if (panel.showDataSeries) {
                items.push({ color: "#1996C6", label: panel.useAdmittance ? "|Y|" : "Mod" })
                items.push({ color: "#C76A34", label: "Phase" })
            }
            if (overlayPts.length > 0) {
                items.push({ color: "#00897B", label: panel.useAdmittance ? "|Y| (sim.)" : "Mod (sim.)" })
                items.push({ color: "#C2185B", label: "Phase (sim.)" })
            }
        } else if (kind === "impedance") {
            if (panel.showDataSeries) {
                items.push({ color: "#1996C6", label: panel.useAdmittance ? "Re(Y)" : "Re" })
                items.push({ color: "#C76A34", label: panel.useAdmittance ? "Im(Y)" : "Im" })
            }
            if (overlayPts.length > 0) {
                items.push({ color: "#00897B", label: panel.useAdmittance ? "Re(Y) (sim.)" : "Re (sim.)" })
                items.push({ color: "#C2185B", label: panel.useAdmittance ? "Im(Y) (sim.)" : "Im (sim.)" })
            }
        } else if (kind === "residuals") {
            items.push({ color: "#1996C6", label: "Re(Z)" })
            items.push({ color: "#C2185B", label: "Im(Z)" })
            return items
            items.push({ color: "#1996C6", label: "|ΔZ|" })
            items.push({ color: "#C76A34", label: "Re(ΔZ)" })
        }
        return items
    }

    function drawPlotLegend(ctx, padL, w, kind, overlayPts) {
        if (!panel.showLegend)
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
        if (panel.suspendPaint || panel._inPaint)
            return
        panel._inPaint = true
        var ctx = canvas.getContext("2d")
        ctx.clearRect(0, 0, canvas.width, canvas.height)
        var kind = panel.dataLogic.tabKind()
        var metrics = panel.axisLogic.plotMetrics(kind)
        var padL = metrics.padL
        var padR = metrics.padR
        var padT = metrics.padT
        var padB = metrics.padB
        var w = metrics.w
        var h = metrics.h
        if (w <= 0 || h <= 0) {
            panel._inPaint = false
            return
        }
        ctx.fillStyle = "#6B7280"
        ctx.font = "11px sans-serif"
        var xLabel = kind === "nyquist"
            ? (panel.useAdmittance ? "Re(Y) (S)" : "Re(Z) (Ω)")
            : "f (Hz)"
        var yLabel = kind === "nyquist"
            ? (panel.useAdmittance ? "Im(Y) (S)" : "-Im(Z) (Ω)")
            : (kind === "bode"
               ? (panel.useAdmittance ? "|Y| (S)" : "Mod(Z) (Ω)")
               : (kind === "residuals" ? "|ΔZ| (Ω)" : (panel.useAdmittance ? "Re(Y) (S)" : "Re(Z) (Ω)")))
        if (kind === "residuals")
            yLabel = "Residual (%)"
        ctx.fillText(xLabel, padL + w / 2 - 24, canvas.height - 8)
        ctx.save()
        ctx.translate(12, padT + h / 2)
        ctx.rotate(-Math.PI / 2)
        ctx.fillText(yLabel, -34, 0)
        ctx.restore()
        if (!panel.hasPlotData) {
            drawUniformGrid(ctx, padL, padT, w, h)
            ctx.fillStyle = Theme.textDisabled
            ctx.font = "12px sans-serif"
            ctx.textAlign = "center"
            ctx.textBaseline = "middle"
            ctx.fillText(panel.emptyPlotMessage, padL + w / 2, padT + h / 2)
            panel._inPaint = false
            return
        }
        var pts = panel.showDataSeries ? panel.dataLogic.visiblePointsSortedByFreq() : []
        var overlayPts = panel.dataLogic.visiblePointsSortedByFreq(panel.overlayRows)
        var resPts = kind === "residuals" ? panel.dataLogic.residualPoints() : []
        if (!pts.length && !overlayPts.length && !resPts.length) {
            panel._inPaint = false
            return
        }
        var axes = panel.axisLogic.currentPlotAxes(kind, w, h)
        var minX = axes.minX
        var maxX = axes.maxX
        var minY1 = axes.minY1
        var maxY1 = axes.maxY1
        var minY2 = axes.minY2
        var maxY2 = axes.maxY2
        if (!isFinite(minX) || !isFinite(maxX) || !isFinite(minY1) || !isFinite(maxY1)
                || !isFinite(minY2) || !isFinite(maxY2)
                || maxX <= minX || maxY1 <= minY1 || maxY2 <= minY2) {
            panel._inPaint = false
            return
        }
        if (kind === "nyquist")
            drawNyquistGridAndTicks(ctx, padL, padT, w, h, minX, maxX, minY1, maxY1,
                                    axes.xTickStep, axes.yTickStep)
        else
            drawDualAxisGridAndTicks(ctx, padL, padT, w, h, padR, axes, kind)

        // Keep panned/zoomed curves inside the plot rectangle. Without this
        // clip, off-axis segments were painted over the legend and tab area.
        ctx.save()
        ctx.beginPath()
        ctx.rect(padL, padT, w, h)
        ctx.clip()
        if (kind === "residuals" && resPts.length > 0) {
            var s0 = seriesXY(resPts, kind, true, padL, w, padT, h, minX, maxX, minY1, maxY1, minY2, maxY2, false)
            drawSeriesXY(ctx, s0.xs, s0.ys, "#1996C6", "#1996C6", true, false)
            var s1 = seriesXY(resPts, kind, true, padL, w, padT, h, minX, maxX, minY1, maxY1, minY2, maxY2, true)
            drawSeriesXY(ctx, s1.xs, s1.ys, "#C2185B", "#C2185B", true, false)
        } else if (kind === "bode") {
            var b0 = seriesXY(pts, kind, false, padL, w, padT, h, minX, maxX, minY1, maxY1, minY2, maxY2, false)
            drawSeriesXY(ctx, b0.xs, b0.ys, "#1996C6", "#1996C6", false, panel.fittingMode)
            var b1 = seriesXY(pts, kind, false, padL, w, padT, h, minX, maxX, minY1, maxY1, minY2, maxY2, true)
            drawSeriesXY(ctx, b1.xs, b1.ys, "#C76A34", "#C76A34", false, panel.fittingMode)
            var bs0 = seriesXY(overlayPts, kind, false, padL, w, padT, h, minX, maxX, minY1, maxY1, minY2, maxY2, false)
            drawSeriesXY(ctx, bs0.xs, bs0.ys, "#00897B", "#00897B", true)
            var bs1 = seriesXY(overlayPts, kind, false, padL, w, padT, h, minX, maxX, minY1, maxY1, minY2, maxY2, true)
            drawSeriesXY(ctx, bs1.xs, bs1.ys, "#C2185B", "#C2185B", true)
        } else if (kind === "impedance") {
            var i0 = seriesXY(pts, kind, false, padL, w, padT, h, minX, maxX, minY1, maxY1, minY2, maxY2, false)
            drawSeriesXY(ctx, i0.xs, i0.ys, "#1996C6", "#1996C6", false, panel.fittingMode)
            var i1 = seriesXY(pts, kind, false, padL, w, padT, h, minX, maxX, minY1, maxY1, minY2, maxY2, true)
            drawSeriesXY(ctx, i1.xs, i1.ys, "#C76A34", "#C76A34", false, panel.fittingMode)
            var is0 = seriesXY(overlayPts, kind, false, padL, w, padT, h, minX, maxX, minY1, maxY1, minY2, maxY2, false)
            drawSeriesXY(ctx, is0.xs, is0.ys, "#00897B", "#00897B", true)
            var is1 = seriesXY(overlayPts, kind, false, padL, w, padT, h, minX, maxX, minY1, maxY1, minY2, maxY2, true)
            drawSeriesXY(ctx, is1.xs, is1.ys, "#C2185B", "#C2185B", true)
        } else {
            if (pts.length > 0) {
                var n0 = seriesXY(pts, kind, false, padL, w, padT, h, minX, maxX, minY1, maxY1, minY2, maxY2, false)
                drawSeriesXY(ctx, n0.xs, n0.ys, "#1996C6", "#1996C6", false, panel.fittingMode)
            }
            if (overlayPts.length > 0) {
                var n1 = seriesXY(overlayPts, kind, false, padL, w, padT, h, minX, maxX, minY1, maxY1, minY2, maxY2, false)
                var fitColor = panel.fittingMode ? "#C2185B" : "#C76A34"
                drawSeriesXY(ctx, n1.xs, n1.ys, fitColor, fitColor, true, false)
            }
        }
        ctx.restore()
        if (kind === "bode") {
            ctx.save()
            ctx.translate(canvas.width - 10, padT + h / 2)
            ctx.rotate(Math.PI / 2)
            ctx.fillText(panel.useAdmittance ? "Phase(Y) (°)" : "-Phase(Z) (°)", -44, 0)
            ctx.restore()
        } else if (kind === "impedance") {
            ctx.save()
            ctx.translate(canvas.width - 10, padT + h / 2)
            ctx.rotate(Math.PI / 2)
            ctx.fillText(panel.useAdmittance ? "Im(Y) (S)" : "-Im(Z) (Ω)", -44, 0)
            ctx.restore()
        }
        drawPlotLegend(ctx, padL, w, kind, overlayPts)
        panel._inPaint = false
    }
}
