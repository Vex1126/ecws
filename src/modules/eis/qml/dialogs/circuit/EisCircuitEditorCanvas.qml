pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import qtbase
import Ms.EIS 1.0

/**
 * DearEIS node_editor: draggable nodes, link output → input ports.
 * Wiring: click/drag from right port → release on left port (or second click).
 */
Item {
    id: root

    readonly property var editor: EisService.circuitEditor
    /** Optional — when set, node label font matches sidebar palette (EisCircuitEditorStyle.fontSmall). */
    property var editorStyle: null
    property real uiScale: Math.min(1.5, Math.max(1.0, Screen.devicePixelRatio))
    readonly property real nodeSizeScale: 0.6
    readonly property int nodeLabelFontSize: editorStyle ? editorStyle.fontSmall : (Theme.fontSizeSmall || 12)
    readonly property real nodeWidth: 50 * nodeSizeScale * uiScale
    readonly property real nodeHeaderHeight: 30 * nodeSizeScale * uiScale
    readonly property real nodeFooterHeight: 15 * nodeSizeScale * uiScale
    readonly property real nodeHeight: nodeHeaderHeight + nodeFooterHeight
    readonly property real headerRatio: nodeHeaderHeight / nodeHeight
    readonly property real portSize: 10 * nodeSizeScale * uiScale
    readonly property real portHit: 22 * nodeSizeScale * uiScale
    readonly property real wireWidth: 1.5 * uiScale

    function nodeBorderColor(kind, invalid, selected) {
        if (invalid)
            return "#f87171"
        if (selected)
            return accentColor
        if (kind === "we" || kind === "cere")
            return darkTheme ? "#4b5563" : (Theme.inesaPrimaryBlue || "#1996C6")
        if (kind === "container")
            return darkTheme ? "#92400e" : "#D97706"
        return darkTheme ? "#4b5563" : (Theme.borderColor2 || "#94A3B8")
    }

    readonly property real nodeCornerRadius: Math.max(2, Math.min(4, nodeWidth * 0.12))
    readonly property int nodeBorderWidthNormal: 1
    readonly property int nodeBorderWidthSelected: 2

    function nodeBorderWidth(selected) {
        return selected ? root.nodeBorderWidthSelected : root.nodeBorderWidthNormal
    }

    function nodeHeaderTopColor(kind, invalid) {
        if (invalid)
            return darkTheme ? "#4a2020" : "#FEE2E2"
        if (kind === "we" || kind === "cere")
            return darkTheme ? "#2a3548" : "#F0F8FC"
        if (kind === "container")
            return darkTheme ? "#3d3520" : "#FFFBEB"
        return darkTheme ? "#2d2d33" : "#FFFFFF"
    }

    function nodeHeaderBottomColor(kind, invalid) {
        if (invalid)
            return darkTheme ? "#4a2020" : "#FEE2E2"
        if (kind === "we" || kind === "cere")
            return darkTheme ? "#2a3548" : "#E8F4FC"
        if (kind === "container")
            return darkTheme ? "#3d3520" : "#FEF3C7"
        return darkTheme ? "#2d2d33" : "#F5F7FA"
    }

    property int linkFromId: 0
    property bool wiringActive: false
    property real wireEndX: 0
    property real wireEndY: 0
    property string wireHint: ""
    property var displayLinks: []
    property real contentWidth: 640
    property real contentHeight: 360
    property bool darkTheme: false
    property color accentColor: Theme.inesaPrimaryBlue || "#2563EB"

    function findNodeById(id) {
        var list = editor.nodes || []
        var want = Number(id)
        for (var i = 0; i < list.length; ++i) {
            if (Number(list[i].id) === want)
                return list[i]
        }
        return null
    }

    property var liveNodePos: ({})
    property int livePosEpoch: 0
    /** Local epoch — forces Repeater/model refresh without relying on graphRevision in C++. */
    property int graphEpoch: 0
    property int selectionRevision: 0
    property int draggingNodeId: 0
    property bool nodeDragActive: false

    function isNodeSelected(nodeId) {
        var want = Number(nodeId)
        var ids = root.editor.selectedNodeIds || []
        for (var i = 0; i < ids.length; ++i) {
            if (Number(ids[i]) === want)
                return true
        }
        return Number(root.editor.selectedNodeId) === want
    }

    function nodePosition(node) {
        if (!node)
            return { x: 0, y: 0 }
        var id = Number(node.id)
        if (root.liveNodePos[id] !== undefined)
            return root.liveNodePos[id]
        return { x: Number(node.x), y: Number(node.y) }
    }

    function setLiveNodePos(nodeId, x, y) {
        var next = Object.assign({}, root.liveNodePos)
        next[Number(nodeId)] = { x: x, y: y }
        root.liveNodePos = next
        root.livePosEpoch++
        root.draggingNodeId = Number(nodeId)
    }

    function clearLiveNodePos(nodeId) {
        var next = Object.assign({}, root.liveNodePos)
        delete next[Number(nodeId)]
        root.liveNodePos = next
        root.livePosEpoch++
        if (root.draggingNodeId === Number(nodeId))
            root.draggingNodeId = 0
    }

    function portCenterY(nodePosY) {
        return nodePosY + nodeHeaderHeight + nodeFooterHeight / 2
    }

    function portCenter(node, isOutput) {
        if (!node)
            return { x: 0, y: 0 }
        var pos = root.nodePosition(node)
        return {
            x: pos.x + (isOutput ? root.nodeWidth : 0),
            y: root.portCenterY(pos.y)
        }
    }

    function inputPortAt(canvasX, canvasY) {
        var list = editor.nodes || []
        var hit = root.wiringActive ? root.portHit * 3 : root.portHit
        var hitR2 = hit * hit
        for (var i = 0; i < list.length; ++i) {
            var n = list[i]
            if (!n.hasInput)
                continue
            var p = root.portCenter(n, false)
            var dx = canvasX - p.x
            var dy = canvasY - p.y
            if (dx * dx + dy * dy <= hitR2)
                return Number(n.id)
        }
        if (!root.wiringActive)
            return 0
        for (var j = 0; j < list.length; ++j) {
            var node = list[j]
            if (!node.hasInput)
                continue
            var nx = root.nodePosition(node).x
            var ny = root.nodePosition(node).y
            var footTop = ny + root.nodeHeaderHeight
            if (canvasX >= nx - hit && canvasX <= nx + root.nodeWidth * 0.5
                    && canvasY >= footTop - hit && canvasY <= footTop + root.nodeFooterHeight + hit)
                return Number(node.id)
        }
        return 0
    }

    function outputPortAt(canvasX, canvasY) {
        var list = editor.nodes || []
        var r2 = root.portHit * root.portHit
        for (var i = 0; i < list.length; ++i) {
            var n = list[i]
            if (!n.hasOutput)
                continue
            var p = root.portCenter(n, true)
            var dx = canvasX - p.x
            var dy = canvasY - p.y
            if (dx * dx + dy * dy <= r2)
                return Number(n.id)
        }
        return 0
    }

    function refreshLinks() {
        root.displayLinks = root.editor.links || []
    }

    function beginWiring(fromId) {
        var node = root.findNodeById(fromId)
        if (!node)
            return
        root.linkFromId = Number(fromId)
        root.wiringActive = true
        var p = root.portCenter(node, true)
        root.wireEndX = p.x
        root.wireEndY = p.y
        root.wireHint = qsTr("拖到目标左侧黄点松开，或再点左侧黄点")
    }

    function finishWiring(toId) {
        var fromId = Number(root.linkFromId)
        var targetId = Number(toId)
        if (fromId === 0 || targetId === 0)
            return false
        if (fromId === targetId) {
            root.wireHint = qsTr("不能连到自身")
            return false
        }
        var ok = root.editor.connectNodes(fromId, targetId)
        if (ok) {
            root.cancelWiring()
            root.wireHint = ""
            return true
        }
        root.wireHint = qsTr("连线失败（请检查 WE/CE+RE 方向）")
        return false
    }

    function finishWiringAtCanvas(canvasX, canvasY) {
        if (root.linkFromId === 0)
            return false
        var toId = root.inputPortAt(canvasX, canvasY)
        if (toId !== 0)
            return root.finishWiring(toId)
        root.wireHint = qsTr("未对准输入端口，请对准左侧黄点松开")
        return false
    }

    function cancelWiring() {
        root.linkFromId = 0
        root.wiringActive = false
    }

    function mapToContentCoords(item, localX, localY) {
        var pt = item.mapToItem(flick.contentItem, localX, localY)
        return { x: pt.x, y: pt.y }
    }

    function wireCurveOffset(p1, p2) {
        var dx = p2.x - p1.x
        var absDx = Math.abs(dx)
        var absDy = Math.abs(p2.y - p1.y)
        return Math.max(22 * uiScale, absDx * 0.5, absDy * 0.4)
    }

    function paintWire(ctx, p1, p2, color, lineWidth) {
        if (!p1 || !p2)
            return
        var dx = p2.x - p1.x
        var dy = p2.y - p1.y
        if (Math.sqrt(dx * dx + dy * dy) <= 0.5)
            return
        var offset = wireCurveOffset(p1, p2)
        ctx.beginPath()
        ctx.moveTo(p1.x, p1.y)
        ctx.bezierCurveTo(p1.x + offset, p1.y, p2.x - offset, p2.y, p2.x, p2.y)
        ctx.strokeStyle = color
        ctx.lineWidth = lineWidth
        ctx.lineCap = "round"
        ctx.lineJoin = "round"
        ctx.stroke()
    }

    function recomputeContentSize() {
        var list = editor.nodes || []
        var maxX = 320
        var maxY = 240
        for (var i = 0; i < list.length; ++i) {
            var n = list[i]
            maxX = Math.max(maxX, Number(n.x) + root.nodeWidth + 80)
            maxY = Math.max(maxY, Number(n.y) + root.nodeHeight + 80)
        }
        root.contentWidth = maxX
        root.contentHeight = maxY
    }

    function refreshFromEditor() {
        root.recomputeContentSize()
        root.refreshLinks()
        if (!root.nodeDragActive) {
            root.liveNodePos = {}
            root.livePosEpoch++
        }
        linksCanvas.requestPaint()
    }

    /** Parse / graph rebuild — reset drag cache and force node delegates to rebuild. */
    function forceGraphRefresh() {
        root.graphEpoch++
        root.liveNodePos = {}
        root.livePosEpoch++
        root.linkFromId = 0
        root.wiringActive = false
        root.refreshFromEditor()
    }

    Connections {
        target: root.editor
        function onGraphChanged() {
            root.graphEpoch++
            root.refreshFromEditor()
        }
        function onGraphRevisionChanged() {
            root.graphEpoch++
            root.refreshFromEditor()
        }
        function onSelectedNodeIdsChanged() {
            root.selectionRevision++
        }
        function onSelectedNodeIdChanged() {
            root.selectionRevision++
        }
    }

    Component.onCompleted: {
        root.recomputeContentSize()
        root.refreshLinks()
    }

    EisCircuitEditorCanvasContent {
        anchors.fill: parent
        host: root
    }
}
