import QtQuick
import QtQuick.Controls
import qtbase
import Ms.EIS 1.0

/**
 * DearEIS CircuitPreview — renders CDC as WE/elements/CE+RE node graph (C++ layout).
 * Node metrics must stay in sync with EisCircuitEditorCanvas.qml.
 * Layout is requested only from EisWorkspacePage / EisService (never from here).
 */
Item {
    id: root

    property string cdc: ""
    /** When true, skip Canvas paint (e.g. during performFit). */
    property bool suspendPaint: false
    property var graph: ({})
    readonly property real uiScale: Math.min(1.5, Math.max(1.0, Screen.devicePixelRatio))
    readonly property real nodeSizeScale: 0.6
    readonly property int nodeLabelFontSize: Theme.fontSizeSmall || 12
    readonly property real nodeWidth: 50 * nodeSizeScale * uiScale
    readonly property real nodeHeaderHeight: 30 * nodeSizeScale * uiScale
    readonly property real nodeFooterHeight: 15 * nodeSizeScale * uiScale
    readonly property real nodeHeight: nodeHeaderHeight + nodeFooterHeight
    readonly property real wireWidth: 1.5 * uiScale
    readonly property color accentColor: Theme.inesaPrimaryBlue || "#2563EB"

    property bool _rebuildScheduled: false
    property string _lastCdc: ""
    property bool _awaitingLayout: false
    /** ScrollView viewport — content is at least this tall/wide. */
    property real viewportMinHeight: 0
    property real viewportMinWidth: 0

    function graphBounds() {
        var nodes = graph.nodes || []
        var margin = 16
        if (!nodes.length)
            return { width: 0, height: 0 }
        var maxX = 0
        var maxY = 0
        for (var i = 0; i < nodes.length; ++i) {
            var n = nodes[i]
            if (!n || !n.label)
                continue
            maxX = Math.max(maxX, Number(n.x || 0) + root.nodeWidth)
            maxY = Math.max(maxY, Number(n.y || 0) + root.nodeHeight)
        }
        return { width: maxX + margin, height: maxY + margin }
    }

    readonly property real graphContentWidth: graphBounds().width
    readonly property real graphContentHeight: graphBounds().height

    readonly property real scrollContentWidth: {
        var w = root.graphContentWidth
        return Math.max(root.viewportMinWidth, w > 0 ? w : root.viewportMinWidth)
    }

    readonly property real scrollContentHeight: {
        var h = root.graphContentHeight
        return Math.max(root.viewportMinHeight, h > 0 ? h : Math.max(root.viewportMinHeight, 120))
    }

    function applyLayoutFromService() {
        if (!cdc || cdc.length === 0) {
            graph = {}
            _awaitingLayout = false
            previewCanvas.requestPaint()
            return
        }
        if (EisService.circuitPreviewCdc !== cdc)
            return
        var cached = EisService.circuitPreviewLayout
        if (cached && cached.nodes && cached.nodes.length > 0) {
            graph = cached
            _lastCdc = cdc
            _awaitingLayout = false
            previewCanvas.requestPaint()
        } else if (EisService.circuitPreviewCdc === cdc) {
            graph = {}
            _awaitingLayout = true
            previewCanvas.requestPaint()
        }
    }

    function rebuildGraph() {
        if (!cdc || cdc.length === 0) {
            graph = {}
            _awaitingLayout = false
            previewCanvas.requestPaint()
            return
        }
        if (EisService.circuitPreviewCdc === cdc) {
            var cached = EisService.circuitPreviewLayout
            if (cached && cached.nodes && cached.nodes.length > 0) {
                graph = cached
                _lastCdc = cdc
                _awaitingLayout = false
                previewCanvas.requestPaint()
                return
            }
        }
        _awaitingLayout = true
    }

    Connections {
        target: EisService
        function onCircuitPreviewLayoutChanged() {
            applyLayoutFromService()
        }
    }

    function scheduleRebuildGraph() {
        if (_rebuildScheduled)
            return
        _rebuildScheduled = true
        Qt.callLater(function() {
            _rebuildScheduled = false
            rebuildGraph()
        })
    }

    function portCenterY(nodeY) {
        return nodeY + nodeHeaderHeight + nodeFooterHeight / 2
    }

    function wireCurveOffset(x1, y1, x2, y2) {
        var absDx = Math.abs(x2 - x1)
        var absDy = Math.abs(y2 - y1)
        return Math.max(22 * uiScale, absDx * 0.5, absDy * 0.4)
    }

    function roundRectPath(ctx, x, y, w, h, r) {
        ctx.beginPath()
        ctx.moveTo(x + r, y)
        ctx.lineTo(x + w - r, y)
        ctx.quadraticCurveTo(x + w, y, x + w, y + r)
        ctx.lineTo(x + w, y + h - r)
        ctx.quadraticCurveTo(x + w, y + h, x + w - r, y + h)
        ctx.lineTo(x + r, y + h)
        ctx.quadraticCurveTo(x, y + h, x, y + h - r)
        ctx.lineTo(x, y + r)
        ctx.quadraticCurveTo(x, y, x + r, y)
        ctx.closePath()
    }

    function paintNode(ctx, n) {
        var isTerminal = (n.label === "WE" || n.label === "CE+RE")
        var isContainer = (n.kind === "container")
                || (n.label && String(n.label).indexOf("Ctr") === 0)
        var isDummy = (n.kind === "dummy") || (n.label === "Dummy" || n.label === ".")
        var x = n.x
        var y = n.y
        var w = root.nodeWidth
        var hh = root.nodeHeaderHeight
        var fh = root.nodeFooterHeight
        var h = root.nodeHeight
        var r = 4

        var headerTop = isTerminal ? "#F0F8FC" : isContainer ? "#FFFBEB" : isDummy ? "#F8FAFC" : "#FFFFFF"
        var headerBottom = isTerminal ? "#E8F4FC" : isContainer ? "#FEF3C7" : isDummy ? "#F8FAFC" : "#F5F7FA"
        var footerColor = "#E2E8F0"
        var borderColor = isTerminal ? "#1996C6" : isContainer ? "#D97706" : "#CBD5E1"

        var grad = ctx.createLinearGradient(x, y, x, y + hh)
        grad.addColorStop(0, headerTop)
        grad.addColorStop(1, headerBottom)

        ctx.save()
        roundRectPath(ctx, x, y, w, h, r)
        ctx.clip()
        ctx.fillStyle = grad
        ctx.fillRect(x, y, w, hh)
        ctx.fillStyle = footerColor
        ctx.fillRect(x, y + hh, w, fh)
        ctx.restore()

        ctx.strokeStyle = borderColor
        ctx.lineWidth = 1
        roundRectPath(ctx, x, y, w, h, r)
        ctx.stroke()

        ctx.fillStyle = "#1F2937"
        ctx.font = isTerminal ? ("500 " + root.nodeLabelFontSize + "px sans-serif")
                               : (root.nodeLabelFontSize + "px sans-serif")
        ctx.textAlign = "center"
        ctx.textBaseline = "middle"
        ctx.fillText(n.label, x + w / 2, y + hh / 2)
    }

    function nodeById(id) {
        var nodes = graph.nodes || []
        for (var i = 0; i < nodes.length; ++i) {
            if (nodes[i].id === id)
                return nodes[i]
        }
        return null
    }

    onCdcChanged: {
        if (cdc === _lastCdc)
            return
        scheduleRebuildGraph()
    }

    Component.onCompleted: scheduleRebuildGraph()

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusSmall
        color: "#F8FAFD"
        border.color: "#E2E8F0"
        border.width: 1

        Canvas {
            id: previewCanvas
            anchors.fill: parent
            anchors.margins: 8
            antialiasing: true

            onPaint: {
                if (root.suspendPaint)
                    return
                var ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)

                var nodes = root.graph.nodes || []
                var edges = root.graph.edges || []
                if (!nodes.length)
                    return

                ctx.strokeStyle = root.accentColor
                ctx.lineWidth = root.wireWidth
                ctx.lineCap = "round"
                ctx.lineJoin = "round"
                for (var e = 0; e < edges.length; ++e) {
                    var from = root.nodeById(edges[e].from)
                    var to = root.nodeById(edges[e].to)
                    if (!from || !to || !from.label || !to.label)
                        continue
                    var x1 = from.x + root.nodeWidth
                    var y1 = root.portCenterY(from.y)
                    var x2 = to.x
                    var y2 = root.portCenterY(to.y)
                    var offset = root.wireCurveOffset(x1, y1, x2, y2)
                    ctx.beginPath()
                    ctx.moveTo(x1, y1)
                    ctx.bezierCurveTo(x1 + offset, y1, x2 - offset, y2, x2, y2)
                    ctx.stroke()
                }

                for (var i = 0; i < nodes.length; ++i) {
                    var n = nodes[i]
                    if (!n.label)
                        continue
                    root.paintNode(ctx, n)
                }
            }

            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
        }

        Label {
            anchors.centerIn: parent
            visible: !(root.graph.nodes && root.graph.nodes.length)
            text: {
                if (root.cdc.length === 0)
                    return qsTr("输入 CDC 后预览等效电路")
                if (root._awaitingLayout)
                    return qsTr("正在生成电路图…")
                return qsTr("无法解析电路 CDC")
            }
            color: Theme.textDisabled
            font.pixelSize: 12
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            width: parent.width - 24
        }
    }
}
