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
    property bool plotDataReady: false
    property int currentTabIndex: 0

    readonly property var plotTabs: includeResidualsTab
        ? ["Nyquist", "Bode", qsTr("实部与虚部"), qsTr("残差")]
        : ["Nyquist", "Bode", qsTr("实部与虚部")]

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
        for (var i = 0; i < data.length; ++i) {
            var df = data[i]
            var ff = null
            for (var j = 0; j < fit.length; ++j) {
                if (Math.abs(Number(fit[j].freq) - Number(df.freq)) < 1e-6) {
                    ff = fit[j]
                    break
                }
            }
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
                pts.push(src[i])
        }
        pts.sort(function(a, b) {
            return Number(a.freq || 0) - Number(b.freq || 0)
        })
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
                    var ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    var kind = root.tabKind()

                    var padL = 56, padR = kind === "bode" ? 48 : 20, padT = 28, padB = 44
                    var w = width - padL - padR
                    var h = height - padT - padB
                    if (w <= 0 || h <= 0)
                        return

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
                    var xLabel = kind === "nyquist" ? "Re(Z) (Ω)" : "f (Hz)"
                    var yLabel = kind === "nyquist" ? "-Im(Z) (Ω)"
                                : (kind === "bode" ? "Mod(Z) (Ω)"
                                : (kind === "residuals" ? "|ΔZ| (Ω)" : "Re(Z) (Ω)"))
                    ctx.fillText(xLabel, padL + w / 2 - 24, height - 8)
                    ctx.save()
                    ctx.translate(12, padT + h / 2)
                    ctx.rotate(-Math.PI / 2)
                    ctx.fillText(yLabel, -34, 0)
                    ctx.restore()

                    if (!root.plotDataReady) {
                        ctx.fillStyle = Theme.textDisabled
                        ctx.font = "12px sans-serif"
                        ctx.textAlign = "center"
                        ctx.textBaseline = "middle"
                        ctx.fillText(qsTr("执行拟合后显示图表"), padL + w / 2, padT + h / 2)
                        return
                    }

                    var pts = root.visiblePointsSortedByFreq()
                    var overlayPts = root.visiblePointsSortedByFreq(root.overlayRows)
                    var resPts = kind === "residuals" ? root.residualPoints() : []
                    if (!pts.length && !overlayPts.length && !resPts.length)
                        return

                    var minX = 1e99, maxX = -1e99
                    var minY1 = 1e99, maxY1 = -1e99
                    var minY2 = 1e99, maxY2 = -1e99

                    function extendRange(series, residualMode) {
                        for (var i = 0; i < series.length; ++i) {
                            var px, py1, py2
                            if (residualMode) {
                                px = root.safeLog10(series[i].freq)
                                py1 = Number(series[i].resMod || 0)
                                py2 = Number(series[i].resRe || 0)
                            } else if (kind === "bode") {
                                px = root.safeLog10(series[i].freq)
                                py1 = Number(series[i].mod || 0)
                                py2 = Number(series[i].negPhase || 0)
                            } else if (kind === "impedance") {
                                px = root.safeLog10(series[i].freq)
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
                    }
                    if (kind === "residuals") {
                        extendRange(resPts, true)
                    } else {
                        extendRange(pts, false)
                        extendRange(overlayPts, false)
                    }
                    if (minX === maxX) { minX -= 1; maxX += 1 }
                    if (minY1 === maxY1) { minY1 -= 1; maxY1 += 1 }
                    if (minY2 === maxY2) { minY2 -= 1; maxY2 += 1 }

                    function mapX(v) { return padL + (v - minX) / (maxX - minX) * w }
                    function mapY1(v) { return padT + (maxY1 - v) / (maxY1 - minY1) * h }
                    function mapY2(v) { return padT + (maxY2 - v) / (maxY2 - minY2) * h }

                    function drawSeries(series, strokeColor, fillColor, getX, getY) {
                        if (!series || !series.length)
                            return
                        ctx.strokeStyle = strokeColor
                        ctx.fillStyle = fillColor
                        ctx.lineWidth = 1.5
                        ctx.beginPath()
                        for (var pi = 0; pi < series.length; ++pi) {
                            var x2 = getX(pi)
                            var y2 = getY(pi)
                            if (pi === 0)
                                ctx.moveTo(x2, y2)
                            else
                                ctx.lineTo(x2, y2)
                        }
                        ctx.stroke()
                        for (var di = 0; di < series.length; ++di) {
                            var xd = getX(di)
                            var yd = getY(di)
                            ctx.beginPath()
                            ctx.arc(xd, yd, 2.8, 0, Math.PI * 2)
                            ctx.fill()
                        }
                    }

                    if (kind === "residuals" && resPts.length > 0) {
                        drawSeries(resPts, "#1996C6", "#1996C6",
                                   function(idx) { return mapX(root.safeLog10(resPts[idx].freq)) },
                                   function(idx) { return mapY1(Number(resPts[idx].resMod || 0)) })
                        drawSeries(resPts, "#C76A34", "#C76A34",
                                   function(idx) { return mapX(root.safeLog10(resPts[idx].freq)) },
                                   function(idx) { return mapY2(Number(resPts[idx].resRe || 0)) })
                    } else if (kind === "bode") {
                        drawSeries(pts, "#1996C6", "#1996C6",
                                   function(idx) { return mapX(root.safeLog10(pts[idx].freq)) },
                                   function(idx) { return mapY1(Number(pts[idx].mod || 0)) })
                        drawSeries(pts, "#C76A34", "#C76A34",
                                   function(idx) { return mapX(root.safeLog10(pts[idx].freq)) },
                                   function(idx) { return mapY2(Number(pts[idx].negPhase || 0)) })
                    } else if (kind === "impedance") {
                        drawSeries(pts, "#1996C6", "#1996C6",
                                   function(idx) { return mapX(root.safeLog10(pts[idx].freq)) },
                                   function(idx) { return mapY1(Number(pts[idx].re || 0)) })
                        drawSeries(pts, "#C76A34", "#C76A34",
                                   function(idx) { return mapX(root.safeLog10(pts[idx].freq)) },
                                   function(idx) { return mapY2(Number(pts[idx].negIm || 0)) })
                    } else {
                        if (pts.length > 0) {
                            drawSeries(pts, "#1996C6", "#1996C6",
                                       function(idx) { return mapX(Number(pts[idx].re || 0)) },
                                       function(idx) { return mapY1(Number(pts[idx].negIm || 0)) })
                        }
                        if (overlayPts.length > 0) {
                            drawSeries(overlayPts, "#C76A34", "#C76A34",
                                       function(idx) { return mapX(Number(overlayPts[idx].re || 0)) },
                                       function(idx) { return mapY1(Number(overlayPts[idx].negIm || 0)) })
                        }
                    }

                    if (kind === "bode") {
                        ctx.save()
                        ctx.translate(width - 10, padT + h / 2)
                        ctx.rotate(Math.PI / 2)
                        ctx.fillText("-Phase(Z) (°)", -44, 0)
                        ctx.restore()
                    } else if (kind === "impedance" || kind === "residuals") {
                        ctx.save()
                        ctx.translate(width - 10, padT + h / 2)
                        ctx.rotate(Math.PI / 2)
                        ctx.fillText(kind === "residuals" ? "Re(ΔZ) (Ω)" : "-Im(Z) (Ω)", -44, 0)
                        ctx.restore()
                    }

                    var legend1 = kind === "nyquist" ? qsTr("数据")
                               : (kind === "bode" ? "Mod" : (kind === "residuals" ? "|ΔZ|" : "Re"))
                    var legend2 = kind === "nyquist" && overlayPts.length > 0 ? root.overlayLegend
                               : (kind === "bode" ? "Phase"
                               : (kind === "impedance" ? "Im" : (kind === "residuals" ? "Re(ΔZ)" : "")))

                    ctx.fillStyle = "#1996C6"
                    ctx.fillRect(padL + w / 2 - 46, 6, 10, 10)
                    ctx.fillStyle = "#6B7280"
                    ctx.fillText(legend1, padL + w / 2 - 30, 16)
                    if (legend2.length > 0) {
                        ctx.fillStyle = "#C76A34"
                        ctx.fillRect(padL + w / 2 + 20, 6, 10, 10)
                        ctx.fillStyle = "#6B7280"
                        ctx.fillText(legend2, padL + w / 2 + 36, 16)
                    }
                }

                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                Connections {
                    target: root
                    function onRowsChanged() {
                        if (root.plotDataReady)
                            plotCanvas.requestPaint()
                    }
                    function onOverlayRowsChanged() {
                        if (root.plotDataReady)
                            plotCanvas.requestPaint()
                    }
                    function onPlotDataReadyChanged() { plotCanvas.requestPaint() }
                }
                Connections {
                    target: root
                    function onCurrentTabIndexChanged() { plotCanvas.requestPaint() }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 32
            Layout.leftMargin: 12
            visible: root.tabKind() === "nyquist"
            CheckBox {
                id: showFreqCheck
                checked: root.showFrequency
                onToggled: root.showFrequency = checked
                text: qsTr("显示频率")
                contentItem: Label {
                    text: parent.text
                    color: theme ? theme.textPrimary : "#f0f0f0"
                    font.pixelSize: 12
                    leftPadding: parent.indicator.width + 6
                    verticalAlignment: Text.AlignVCenter
                }
            }
            Item { Layout.fillWidth: true }
        }
    }
}
