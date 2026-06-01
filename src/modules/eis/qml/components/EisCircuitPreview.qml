import QtQuick
import QtQuick.Controls
import qtbase
import Ms.EIS 1.0

/**
 * DearEIS CircuitPreview — renders CDC as WE/elements/CE+RE node graph (C++ layout).
 */
Item {
    id: root

    property string cdc: ""
    property var graph: ({})
    property real nodeWidth: 72
    property real nodeHeight: 28

    property bool _rebuildScheduled: false
    property string _lastCdc: ""

    function rebuildGraph() {
        if (!cdc || cdc.length === 0) {
            graph = {}
            previewCanvas.requestPaint()
            return
        }
        if (EisService.circuitPreviewCdc === cdc) {
            var cached = EisService.circuitPreviewLayout
            if (cached && cached.nodes && cached.nodes.length > 0) {
                console.warn("[EIS heavy] circuitPreview use cached layout nodes=", cached.nodes.length)
                graph = cached
                _lastCdc = cdc
                previewCanvas.requestPaint()
                return
            }
        }
        circuitCppDefer.cdc = cdc
        circuitCppDefer.restart()
    }

    Timer {
        id: circuitCppDefer
        interval: 50
        repeat: false
        property string cdc: ""
        onTriggered: {
            if (!cdc || cdc.length === 0)
                return
            console.warn("[EIS heavy] circuitPreview fallback C++ begin cdc=", cdc)
            var layout = EisService.circuitPreviewFromCdc(cdc)
            console.warn("[EIS heavy] circuitPreview fallback C++ done nodes=",
                         (layout && layout.nodes) ? layout.nodes.length : 0)
            root.graph = layout && typeof layout === "object" ? layout : {}
            root._lastCdc = cdc
            previewCanvas.requestPaint()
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
                var ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)

                var nodes = root.graph.nodes || []
                var edges = root.graph.edges || []
                if (!nodes.length)
                    return

                ctx.strokeStyle = "#94A3B8"
                ctx.lineWidth = 1.5
                for (var e = 0; e < edges.length; ++e) {
                    var from = root.nodeById(edges[e].from)
                    var to = root.nodeById(edges[e].to)
                    if (!from || !to || !from.label || !to.label)
                        continue
                    ctx.beginPath()
                    ctx.moveTo(from.x + root.nodeWidth, from.y + root.nodeHeight / 2)
                    ctx.lineTo(to.x, to.y + root.nodeHeight / 2)
                    ctx.stroke()
                }

                for (var i = 0; i < nodes.length; ++i) {
                    var n = nodes[i]
                    if (!n.label)
                        continue
                    var isTerminal = (n.label === "WE" || n.label === "CE+RE")
                    ctx.fillStyle = isTerminal ? "#E8F4FC" : "#FFFFFF"
                    ctx.strokeStyle = isTerminal ? "#1996C6" : "#CBD5E1"
                    ctx.lineWidth = 1
                    var r = 4
                    var x = n.x
                    var y = n.y
                    var w = root.nodeWidth
                    var h = root.nodeHeight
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
                    ctx.fill()
                    ctx.stroke()

                    ctx.fillStyle = "#1F2937"
                    ctx.font = isTerminal ? "500 11px sans-serif" : "11px sans-serif"
                    ctx.textAlign = "center"
                    ctx.textBaseline = "middle"
                    ctx.fillText(n.label, x + w / 2, y + h / 2)
                }
            }

            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
        }

        Label {
            anchors.centerIn: parent
            visible: !(root.graph.nodes && root.graph.nodes.length)
            text: root.cdc.length > 0 ? qsTr("无法解析电路 CDC") : qsTr("输入 CDC 后预览等效电路")
            color: Theme.textDisabled
            font.pixelSize: 12
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            width: parent.width - 24
        }
    }
}
