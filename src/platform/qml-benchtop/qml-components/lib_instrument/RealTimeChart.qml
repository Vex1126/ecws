import QtQuick 2.15
import QtQuick.Controls 2.15
import "../lib_input"

// 无 QtCharts：双系列、游标、缩放按钮、左键平移；dataPoints 为 {t,y}
Item {
    id: root
    width: 600
    height: 400

    property string title: "实时曲线"
    property string xAxisLabel: "时间 (s)"
    property string yAxisLabel: "值"
    property color backgroundColor: "#2d2d2d"
    property color lineColor: "#206DB1"
    property color lineColor2: "#2A7BC4"
    property color gridColor: "#404040"
    property color textColor: "#ffffff"
    property color crosshairColor: "#ffcc00"
    property var dataPoints: []
    property var dataPoints2: []
    property real tStart: 0
    property real tWindow: 20
    property real yMin: -1.2
    property real yMax: 1.2
    property bool showSecondSeries: true
    property bool showCrosshair: true
    property real cursorTime: 0
    property real cursorY1: 0
    property real cursorY2: 0
    property real linkedTime: -1
    property color linkedTimeColor: "#ff5555"
    property real _elapsed: 0
    property real _mx: -1
    property real _panX0: 0
    property real _t0AtPan: 0
    signal timeCursorChanged(real t, real y1, real y2)

    function addData(t, y) {
        var a = dataPoints ? dataPoints.slice(0) : []
        a.push({ t: t, y: y })
        if (a.length > 4000) a = a.slice(a.length - 4000)
        dataPoints = a
        cvs.requestPaint()
    }
    function clearData() {
        dataPoints = []
        dataPoints2 = []
        cvs.requestPaint()
    }
    function addData2(t, y) {
        var b = dataPoints2 ? dataPoints2.slice(0) : []
        b.push({ t: t, y: y })
        if (b.length > 4000) b = b.slice(b.length - 4000)
        dataPoints2 = b
        cvs.requestPaint()
    }
    function zoom(f) {
        var tmid = tStart + tWindow / 2
        var wnew = tWindow * f
        wnew = Math.max(2, Math.min(360, wnew))
        tStart = tmid - wnew / 2
        tWindow = wnew
        cvs.requestPaint()
    }

    Timer {
        interval: 80
        running: true
        repeat: true
        onTriggered: { root._elapsed += 0.08; cvs.requestPaint() }
    }

    Card {
        anchors.fill: parent
        title: root.title
        backgroundColor: root.backgroundColor

        Column {
            width: parent.width
            spacing: 6
            Text {
                width: parent.width
                text: "TIC 双系列 | 缩放± | 左键拖移 | 游标 t=" + root.cursorTime.toFixed(2) + "s  y1=" + root.cursorY1.toFixed(2)
                color: root.textColor
                font.pixelSize: 11
                wrapMode: Text.WordWrap
            }
            Text {
                text: root.xAxisLabel + "  " + root.tStart.toFixed(1) + " — " + (root.tStart + root.tWindow).toFixed(1) + " s"
                color: root.textColor
                font.pixelSize: 10
                opacity: 0.85
            }
            Row {
                spacing: 6
                Button { text: "─"; onClicked: zoom(1.12); width: 32 }
                Button { text: "＋"; onClicked: zoom(0.88); width: 32 }
            }

            Item {
                width: parent.width
                height: 260
                Canvas {
                    id: cvs
                    anchors.fill: parent
                onPaint: {
                    var ctx = getContext("2d")
                    var w = cvs.width
                    var h = cvs.height
                    var plotH = h - 4
                    ctx.clearRect(0, 0, w, h)
                    ctx.strokeStyle = root.gridColor
                    for (var gi = 0; gi <= 8; gi++) {
                        var gy = (plotH / 8) * gi
                        ctx.beginPath()
                        ctx.moveTo(0, gy)
                        ctx.lineTo(w, gy)
                        ctx.lineWidth = 0.5
                        ctx.stroke()
                    }
                    for (var gj = 0; gj <= 8; gj++) {
                        var gx = (w / 8) * gj
                        ctx.beginPath()
                        ctx.moveTo(gx, 0)
                        ctx.lineTo(gx, plotH)
                        ctx.stroke()
                    }
                    var el = root._elapsed
                    function s1(t) { return Math.sin(t * 0.8 + el * 0.12) }
                    function s2(t) { return 0.55 * Math.sin(t * 0.8 + el * 0.12 + 1.2) }
                    function p1(t) {
                        if (!root.dataPoints || root.dataPoints.length === 0) return s1(t)
                        var b = s1(t), dm = 1e9, k, p, d
                        for (k = 0; k < root.dataPoints.length; k++) {
                            p = root.dataPoints[k]
                            d = Math.abs(p.t - t)
                            if (d < dm) { dm = d; b = p.y }
                        }
                        return b
                    }
                    function p2(t) {
                        if (!root.dataPoints2 || root.dataPoints2.length === 0) return s2(t)
                        var b2 = s2(t), d3 = 1e9, m, q, d0
                        for (m = 0; m < root.dataPoints2.length; m++) {
                            q = root.dataPoints2[m]
                            d0 = Math.abs(q.t - t)
                            if (d0 < d3) { d3 = d0; b2 = q.y }
                        }
                        return b2
                    }
                    function tToX(t) { return (t - root.tStart) / root.tWindow * w }
                    function y2p(y) { return plotH - (y - root.yMin) / (root.yMax - root.yMin) * plotH }
                    ctx.strokeStyle = root.textColor
                    ctx.lineWidth = 1
                    ctx.beginPath()
                    ctx.moveTo(0, plotH)
                    ctx.lineTo(w, plotH)
                    ctx.stroke()
                    ctx.strokeStyle = root.lineColor
                    ctx.lineWidth = 2
                    ctx.beginPath()
                    for (var x0 = 0; x0 < w; x0 += 1) {
                        var tt0 = root.tStart + (x0 / w) * root.tWindow
                        var yy0 = p1(tt0)
                        var ppy = y2p(yy0)
                        if (x0 === 0) ctx.moveTo(x0, ppy)
                        else ctx.lineTo(x0, ppy)
                    }
                    ctx.stroke()
                    if (root.showSecondSeries) {
                        ctx.strokeStyle = root.lineColor2
                        ctx.beginPath()
                        for (var x1 = 0; x1 < w; x1 += 1) {
                            var t1 = root.tStart + (x1 / w) * root.tWindow
                            var yb1 = p2(t1)
                            var py2 = y2p(yb1)
                            if (x1 === 0) ctx.moveTo(x1, py2)
                            else ctx.lineTo(x1, py2)
                        }
                        ctx.stroke()
                    }
                    if (root.linkedTime >= root.tStart && root.linkedTime <= root.tStart + root.tWindow) {
                        var lx = tToX(root.linkedTime)
                        ctx.strokeStyle = root.linkedTimeColor
                        ctx.setLineDash([4, 3])
                        ctx.beginPath()
                        ctx.moveTo(lx, 0)
                        ctx.lineTo(lx, plotH)
                        ctx.lineWidth = 1.2
                        ctx.stroke()
                        ctx.setLineDash([])
                    }
                    if (root.showCrosshair && root._mx >= 0) {
                        ctx.strokeStyle = root.crosshairColor
                        ctx.setLineDash([2, 2])
                        ctx.beginPath()
                        ctx.moveTo(root._mx, 0)
                        ctx.lineTo(root._mx, plotH)
                        var ct = root.tStart + (root._mx / w) * root.tWindow
                        var cyy = p1(ct)
                        ctx.moveTo(0, y2p(cyy))
                        ctx.lineTo(w, y2p(cyy))
                        ctx.stroke()
                        ctx.setLineDash([])
                    }
                    ctx.fillStyle = root.textColor
                    ctx.font = "10px sans-serif"
                    ctx.fillText(root.yAxisLabel, 2, 11)
                }
                }
                MouseArea {
                id: mArea
                anchors.fill: parent
                preventStealing: true
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton
                onPositionChanged: function (mouse) {
                    root._mx = mouse.x
                    var t = root.tStart + (mouse.x / cvs.width) * root.tWindow
                    if (mArea.pressed) {
                        var dx = mouse.x - _panX0
                        tStart = _t0AtPan - dx / cvs.width * tWindow
                    }
                    var e = root._elapsed
                    var v1, v2, tt = t
                    if (!dataPoints || dataPoints.length === 0) v1 = Math.sin(tt * 0.8 + e * 0.12)
                    else {
                        var b = 0, dm = 1e9, k, p, d
                        for (k = 0; k < dataPoints.length; k++) {
                            p = dataPoints[k]
                            d = Math.abs(p.t - tt)
                            if (d < dm) { dm = d; b = p.y }
                        }
                        v1 = b
                    }
                    if (!dataPoints2 || dataPoints2.length === 0) v2 = 0.55 * Math.sin(tt * 0.8 + e * 0.12 + 1.2)
                    else {
                        var b2 = 0, d3 = 1e9, m, q, d0
                        for (m = 0; m < dataPoints2.length; m++) {
                            q = dataPoints2[m]
                            d0 = Math.abs(q.t - tt)
                            if (d0 < d3) { d3 = d0; b2 = q.y }
                        }
                        v2 = b2
                    }
                    root.cursorTime = t
                    root.cursorY1 = v1
                    root.cursorY2 = v2
                    timeCursorChanged(t, v1, v2)
                    cvs.requestPaint()
                }
                onExited: { root._mx = -1; cvs.requestPaint() }
                onPressed: function (mouse) {
                    _panX0 = mouse.x
                    _t0AtPan = tStart
                }
                }
            }
        }
    }
}
