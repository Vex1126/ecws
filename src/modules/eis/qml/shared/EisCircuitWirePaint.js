.pragma library

/** Port fan-out offsets for multi-link nodes (DearEIS-style). */
function buildPortOffsets(links, portSpread) {
    var n = links.length
    var outCount = {}
    var inCount = {}
    var outPos = {}
    var inPos = {}
    var outIdxArr = new Array(n)
    var inIdxArr = new Array(n)
    for (var e0 = 0; e0 < n; ++e0) {
        var f0 = Number(links[e0].from)
        var t0 = Number(links[e0].to)
        outCount[f0] = (outCount[f0] || 0) + 1
        inCount[t0] = (inCount[t0] || 0) + 1
    }
    for (var e1 = 0; e1 < n; ++e1) {
        var f1 = Number(links[e1].from)
        var t1 = Number(links[e1].to)
        var oi = outPos[f1] || 0
        var ii = inPos[t1] || 0
        outPos[f1] = oi + 1
        inPos[t1] = ii + 1
        outIdxArr[e1] = oi
        inIdxArr[e1] = ii
    }
    return {
        outCount: outCount,
        inCount: inCount,
        outIdxArr: outIdxArr,
        inIdxArr: inIdxArr,
        portSpread: portSpread
    }
}

function portYOffset(index, count, spread) {
    if (count <= 1)
        return 0
    return (index - (count - 1) / 2) * spread
}

function clamp(value, lo, hi) {
    return Math.max(lo, Math.min(hi, value))
}

/**
 * DearPyGui mvNodeEditor / imnodes LinkType::Cubic (Python 版默认连线):
 * 控制点与端口 Y 对齐，只在 X 方向延伸 → 平滑 S 形，无直角、无下垂鼓包。
 * ref: imnodes link nudge = max(|dx| * 0.5, minCurvature)
 */
function linkNudge(dx, uiScale) {
    var absDx = Math.abs(dx)
    if (absDx < 4)
        return absDx * 0.35
    // Control points must stay inside [x1, x2]; crossing causes loop/kink artifacts.
    var ideal = clamp(absDx * 0.48, 14 * uiScale, 72 * uiScale)
    return Math.min(ideal, absDx * 0.45)
}

function paintNodeEditorLink(ctx, x1, y1, x2, y2, uiScale) {
    var dx = x2 - x1
    var dy = y2 - y1
    if (Math.sqrt(dx * dx + dy * dy) <= 0.5)
        return

    ctx.beginPath()
    ctx.moveTo(x1, y1)

    // 同一行：直线（Python 同行也是直的）
    if (Math.abs(dy) < 2 && dx > 0) {
        ctx.lineTo(x2, y2)
        ctx.stroke()
        return
    }

    var nudge = linkNudge(dx, uiScale)

    if (dx >= 4) {
        ctx.bezierCurveTo(x1 + nudge, y1, x2 - nudge, y2, x2, y2)
    } else {
        // 节点列距很小时缩小 nudge，仍保持平滑
        var half = Math.max(Math.abs(dx) * 0.48, 12 * uiScale)
        ctx.bezierCurveTo(x1 + half, y1, x2 - half, y2, x2, y2)
    }
    ctx.stroke()
}

function paintWire(ctx, p1, p2, color, lineWidth, uiScale) {
    if (!p1 || !p2)
        return
    ctx.strokeStyle = color
    ctx.lineWidth = lineWidth
    ctx.lineCap = "round"
    ctx.lineJoin = "round"
    paintNodeEditorLink(ctx, p1.x, p1.y, p2.x, p2.y, uiScale)
}

function edgeKey(from, to) {
    return Number(from) + ">" + Number(to)
}

/**
 * Dummy 节点在预览中不可见；将其入/出边按 Y 配对桥接（DearEIS 汇合/分叉点），
 * 避免中间出现“断线缺口”（如 R(RQ)(RQ) 两组并联之间的 Dummy）。
 */
function expandEdgesBypassingDummy(edges, resolveNode, portCenterY) {
    var byFrom = {}
    var byTo = {}
    var dummyIds = {}
    for (var i = 0; i < edges.length; ++i) {
        var f = Number(edges[i].from)
        var t = Number(edges[i].to)
        if (!byFrom[f])
            byFrom[f] = []
        byFrom[f].push(t)
        if (!byTo[t])
            byTo[t] = []
        byTo[t].push(f)
        var nTo = resolveNode(t)
        if (nTo && nTo.kind === "dummy")
            dummyIds[t] = true
        var nFrom = resolveNode(f)
        if (nFrom && nFrom.kind === "dummy")
            dummyIds[f] = true
    }

    var skip = {}
    var bridged = []

    for (var dummyIdStr in dummyIds) {
        var d = Number(dummyIdStr)
        var ins = byTo[d] || []
        var outs = byFrom[d] || []
        if (!ins.length || !outs.length)
            continue

        if (ins.length === 1 && outs.length === 1) {
            bridged.push({ from: ins[0], to: outs[0] })
            skip[edgeKey(ins[0], d)] = true
            skip[edgeKey(d, outs[0])] = true
            continue
        }

        var inNodes = []
        for (var ii = 0; ii < ins.length; ++ii) {
            var ni = resolveNode(ins[ii])
            if (ni)
                inNodes.push({ id: ins[ii], y: portCenterY(ni.y) })
        }
        var outNodes = []
        for (var oo = 0; oo < outs.length; ++oo) {
            var no = resolveNode(outs[oo])
            if (no)
                outNodes.push({ id: outs[oo], y: portCenterY(no.y) })
        }
        inNodes.sort(function(a, b) { return a.y - b.y })
        outNodes.sort(function(a, b) { return a.y - b.y })
        var pairs = Math.min(inNodes.length, outNodes.length)
        for (var k = 0; k < pairs; ++k) {
            bridged.push({ from: inNodes[k].id, to: outNodes[k].id })
            skip[edgeKey(inNodes[k].id, d)] = true
            skip[edgeKey(d, outNodes[k].id)] = true
        }
    }

    var result = bridged.slice()
    for (var j = 0; j < edges.length; ++j) {
        var key = edgeKey(edges[j].from, edges[j].to)
        if (!skip[key])
            result.push(edges[j])
    }
    return result
}

function paintEdgeList(ctx, edges, resolveNode, portCenterY, nodeWidth, portSpread, wireColor, lineWidth, uiScale, rowTolerance, bypassDummy) {
    var drawEdges = (bypassDummy === false)
            ? edges
            : expandEdgesBypassingDummy(edges, resolveNode, portCenterY)
    var offsets = buildPortOffsets(drawEdges, portSpread)
    var rowTol = (rowTolerance !== undefined) ? rowTolerance : 4
    var seen = {}
    for (var e = 0; e < drawEdges.length; ++e) {
        var fId = Number(drawEdges[e].from)
        var tId = Number(drawEdges[e].to)
        var ek = edgeKey(fId, tId)
        if (seen[ek])
            continue
        seen[ek] = true

        var from = resolveNode(drawEdges[e].from)
        var to = resolveNode(drawEdges[e].to)
        if (!from || !to)
            continue
        var oc = offsets.outCount[fId] || 1
        var ic = offsets.inCount[tId] || 1
        var yOff1 = portYOffset(offsets.outIdxArr[e], oc, offsets.portSpread)
        var yOff2 = portYOffset(offsets.inIdxArr[e], ic, offsets.portSpread)
        var x1 = from.x + nodeWidth
        var baseY1 = portCenterY(from.y)
        var baseY2 = portCenterY(to.y)
        // 同一行串联：不用端口扇出偏移，避免中间段弯弯曲曲（DearEIS 同行直线）
        var sameRow = Math.abs(baseY2 - baseY1) < rowTol
        var y1 = sameRow ? baseY1 : (baseY1 + yOff1)
        var y2 = sameRow ? baseY2 : (baseY2 + yOff2)
        var x2 = to.x
        paintWire(ctx, { x: x1, y: y1 }, { x: x2, y: y2 }, wireColor, lineWidth, uiScale)
    }
}
