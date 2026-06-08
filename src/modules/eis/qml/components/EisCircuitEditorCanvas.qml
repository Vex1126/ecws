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

    Rectangle {
        anchors.fill: parent
        color: root.darkTheme ? "#1f1f24" : "#F8FAFD"
        border.color: root.darkTheme ? "#3f3f48" : "#D5DEE8"
        border.width: 1
        radius: Theme.radiusSmall || 4

        Flickable {
            id: flick
            anchors.fill: parent
            anchors.margins: 4
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            interactive: !root.wiringActive && !root.nodeDragActive
            pressDelay: 0
            contentWidth: root.contentWidth
            contentHeight: root.contentHeight

            DropArea {
                z: -10
                width: flick.contentWidth
                height: flick.contentHeight
                enabled: !root.wiringActive
                keys: ["application/x-eis-element-symbol"]
                onDropped: function(drop) {
                    var sym = drop.getDataAsString("application/x-eis-element-symbol")
                    if (!sym || sym.length === 0)
                        return
                    var nx = drop.x - root.nodeWidth / 2
                    var ny = drop.y - root.nodeHeight / 2
                    if (sym === "Ctr")
                        root.editor.addContainer("R", Math.max(0, nx), Math.max(0, ny))
                    else
                        root.editor.addElement(sym, Math.max(0, nx), Math.max(0, ny))
                }
            }

            // --- committed links + preview wire (smooth bezier curves) ---
            Canvas {
                id: linksCanvas
                z: 1
                width: flick.contentWidth
                height: flick.contentHeight
                antialiasing: true

                onPaint: {
                    var ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    var _epoch = root.livePosEpoch
                    var _graphEpoch = root.graphEpoch
                    var links = root.displayLinks
                    var wireColor = root.darkTheme ? "#9ca3af" : root.accentColor
                    var lineW = root.wireWidth
                    for (var i = 0; i < links.length; ++i) {
                        var fromNode = root.findNodeById(links[i].from)
                        var toNode = root.findNodeById(links[i].to)
                        root.paintWire(ctx,
                                       root.portCenter(fromNode, true),
                                       root.portCenter(toNode, false),
                                       wireColor,
                                       lineW)
                    }
                    if (root.wiringActive && root.linkFromId !== 0) {
                        var previewFrom = root.findNodeById(root.linkFromId)
                        root.paintWire(ctx,
                                       root.portCenter(previewFrom, true),
                                       { x: root.wireEndX, y: root.wireEndY },
                                       "#F59E0B",
                                       lineW)
                    }
                }

                Connections {
                    target: root
                    function onLivePosEpochChanged() { linksCanvas.requestPaint() }
                    function onWireEndXChanged() { linksCanvas.requestPaint() }
                    function onWireEndYChanged() { linksCanvas.requestPaint() }
                    function onWiringActiveChanged() { linksCanvas.requestPaint() }
                    function onDisplayLinksChanged() { linksCanvas.requestPaint() }
                    function onDarkThemeChanged() { linksCanvas.requestPaint() }
                    function onAccentColorChanged() { linksCanvas.requestPaint() }
                }
                Connections {
                    target: root.editor
                    function onGraphChanged() { linksCanvas.requestPaint() }
                }
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                Component.onCompleted: requestPaint()
            }

            // --- nodes (body + ports move together) ---
            Repeater {
                id: nodeRepeater
                model: {
                    var _epoch = root.graphEpoch
                    return root.editor.nodes
                }
                z: 2

                delegate: Item {
                    id: nodeItem
                    required property var modelData
                    required property int index

                    width: root.nodeWidth
                    height: root.nodeHeight

                    property real dragAnchorX: 0
                    property real dragAnchorY: 0
                    property real dragOriginX: 0
                    property real dragOriginY: 0

                    function syncFromModel() {
                        if (root.nodeDragActive && Number(root.draggingNodeId) === Number(modelData.id))
                            return
                        nodeItem.x = Number(modelData.x)
                        nodeItem.y = Number(modelData.y)
                    }

                    Component.onCompleted: nodeItem.syncFromModel()
                    onModelDataChanged: nodeItem.syncFromModel()

                    Connections {
                        target: root.editor
                        function onGraphChanged() {
                            nodeItem.syncFromModel()
                        }
                    }

                    Item {
                        id: nodeVisual
                        anchors.fill: parent
                        z: 0

                        readonly property bool nodeSelected: {
                            var _sel = root.selectionRevision
                            return root.isNodeSelected(modelData.id)
                        }
                        readonly property color borderColor: root.nodeBorderColor(
                            modelData.kind, modelData.invalid, nodeSelected)
                        readonly property int borderWidth: root.nodeBorderWidth(nodeSelected)

                        Rectangle {
                            id: nodeBody
                            anchors.fill: parent
                            radius: root.nodeCornerRadius
                            color: root.nodeHeaderBottomColor(modelData.kind, modelData.invalid)
                            clip: true

                            Rectangle {
                                id: headerBand
                                width: parent.width
                                height: parent.height * root.headerRatio
                                gradient: Gradient {
                                    orientation: Gradient.Vertical
                                    GradientStop {
                                        position: 0
                                        color: root.nodeHeaderTopColor(modelData.kind, modelData.invalid)
                                    }
                                    GradientStop {
                                        position: 1
                                        color: root.nodeHeaderBottomColor(modelData.kind, modelData.invalid)
                                    }
                                }
                            }

                            Rectangle {
                                id: footerBand
                                width: parent.width
                                height: parent.height - headerBand.height
                                y: headerBand.height
                                color: {
                                    var _sel = root.selectionRevision
                                    if (modelData.invalid)
                                        return root.darkTheme ? "#7f1d1d" : "#FCA5A5"
                                    if (nodeVisual.nodeSelected)
                                        return root.accentColor
                                    return root.darkTheme ? "#52525b" : "#E2E8F0"
                                }
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: (headerBand.height - height) / 2
                                width: parent.width - 4
                                horizontalAlignment: Text.AlignHCenter
                                text: {
                                    if (modelData.kind === "container" && modelData.innerCdc) {
                                        var inner = modelData.innerCdc
                                        if (inner.length > 0 && inner[0] === "[")
                                            inner = inner.substring(1, inner.length - 1)
                                        return inner.length > 0 ? ("Ctr\n" + inner) : "Ctr"
                                    }
                                    return modelData.label || ""
                                }
                                font.pixelSize: root.nodeLabelFontSize
                                color: root.darkTheme ? "#ececf0" : Theme.textPrimary
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: root.nodeCornerRadius
                            color: "transparent"
                            border.width: nodeVisual.borderWidth
                            border.color: nodeVisual.borderColor
                            antialiasing: true
                            z: 1
                        }
                    }

                    MouseArea {
                        id: headerSelect
                        z: 1
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: root.nodeHeaderHeight
                        enabled: !root.wiringActive
                        cursorShape: Qt.ArrowCursor
                        onPressed: function(mouse) {
                            root.editor.selectNode(modelData.id, mouse.modifiers & Qt.ControlModifier)
                        }
                    }

                    Rectangle {
                        visible: modelData.hasInput
                        width: root.portSize
                        height: root.portSize
                        radius: width / 2
                        x: -root.portSize / 2
                        y: root.nodeHeaderHeight + (root.nodeFooterHeight - height) / 2
                        z: 10
                        color: "#EAB308"
                        border.color: "#FFFFFF"
                        border.width: 1.5
                        ToolTip.visible: inPortMa.containsMouse
                        ToolTip.text: qsTr("输入端口：连线模式下点此或拖入此处；Ctrl+点击断开")
                        MouseArea {
                            id: inPortMa
                            anchors.centerIn: parent
                            width: root.wiringActive ? root.portHit * 3 : root.portHit
                            height: root.wiringActive ? root.portHit * 3 : root.portHit
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: function(mouse) {
                                mouse.accepted = true
                                if (root.linkFromId !== 0 && !(mouse.modifiers & Qt.ControlModifier))
                                    root.finishWiring(Number(modelData.id))
                            }
                            onClicked: function(mouse) {
                                mouse.accepted = true
                                if (mouse.modifiers & Qt.ControlModifier) {
                                    if (root.linkFromId !== 0) {
                                        root.editor.disconnectNodes(root.linkFromId, modelData.id)
                                        root.cancelWiring()
                                    } else {
                                        var links = root.displayLinks
                                        var toId = Number(modelData.id)
                                        for (var i = 0; i < links.length; ++i) {
                                            if (Number(links[i].to) === toId) {
                                                root.editor.disconnectNodes(links[i].from, links[i].to)
                                                break
                                            }
                                        }
                                    }
                                    return
                                }
                                if (root.linkFromId !== 0)
                                    root.finishWiring(Number(modelData.id))
                            }
                            onReleased: function(mouse) {
                                mouse.accepted = true
                                if (root.wiringActive && root.linkFromId !== 0
                                        && !(mouse.modifiers & Qt.ControlModifier))
                                    root.finishWiring(Number(modelData.id))
                            }
                        }
                    }

                    Rectangle {
                        visible: modelData.hasOutput
                        width: root.portSize
                        height: root.portSize
                        radius: width / 2
                        x: parent.width - root.portSize / 2
                        y: root.nodeHeaderHeight + (root.nodeFooterHeight - height) / 2
                        z: 10
                        color: Number(root.linkFromId) === Number(modelData.id)
                               ? "#F59E0B"
                               : "#EAB308"
                        border.color: "#FFFFFF"
                        border.width: 1.5
                        ToolTip.visible: outPortMa.containsMouse
                        ToolTip.text: qsTr("输出端口：按住拖到目标左侧黄点")
                        MouseArea {
                            id: outPortMa
                            anchors.centerIn: parent
                            width: root.portHit
                            height: root.portHit
                            hoverEnabled: true
                            cursorShape: Qt.CrossCursor
                            onPressed: function(mouse) {
                                mouse.accepted = true
                                root.beginWiring(Number(modelData.id))
                                var mapped = root.mapToContentCoords(outPortMa, mouse.x, mouse.y)
                                root.wireEndX = mapped.x
                                root.wireEndY = mapped.y
                            }
                            onPositionChanged: function(mouse) {
                                if (!root.wiringActive
                                        || Number(root.linkFromId) !== Number(modelData.id))
                                    return
                                var mapped = root.mapToContentCoords(outPortMa, mouse.x, mouse.y)
                                root.wireEndX = mapped.x
                                root.wireEndY = mapped.y
                            }
                            onReleased: function(mouse) {
                                mouse.accepted = true
                                if (!root.wiringActive
                                        || Number(root.linkFromId) !== Number(modelData.id))
                                    return
                                var mapped = root.mapToContentCoords(outPortMa, mouse.x, mouse.y)
                                root.wireEndX = mapped.x
                                root.wireEndY = mapped.y
                                root.finishWiringAtCanvas(mapped.x, mapped.y)
                            }
                            onClicked: function(mouse) {
                                mouse.accepted = true
                                if (Number(root.linkFromId) !== Number(modelData.id))
                                    root.beginWiring(Number(modelData.id))
                            }
                        }
                    }

                    MouseArea {
                        id: footerDrag
                        z: 2
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: root.nodeFooterHeight
                        enabled: !root.wiringActive
                        cursorShape: Qt.SizeAllCursor
                        onPressed: function(mouse) {
                            root.editor.selectNode(modelData.id, mouse.modifiers & Qt.ControlModifier)
                            var p = root.mapToContentCoords(footerDrag, mouse.x, mouse.y)
                            nodeItem.dragAnchorX = p.x
                            nodeItem.dragAnchorY = p.y
                            nodeItem.dragOriginX = nodeItem.x
                            nodeItem.dragOriginY = nodeItem.y
                            root.nodeDragActive = true
                            root.draggingNodeId = Number(modelData.id)
                            root.setLiveNodePos(Number(modelData.id), nodeItem.x, nodeItem.y)
                        }
                        onPositionChanged: function(mouse) {
                            if (!footerDrag.pressed)
                                return
                            var p = root.mapToContentCoords(footerDrag, mouse.x, mouse.y)
                            var maxX = flick.contentWidth - nodeItem.width
                            var maxY = flick.contentHeight - nodeItem.height
                            nodeItem.x = Math.max(0, Math.min(maxX, nodeItem.dragOriginX + (p.x - nodeItem.dragAnchorX)))
                            nodeItem.y = Math.max(0, Math.min(maxY, nodeItem.dragOriginY + (p.y - nodeItem.dragAnchorY)))
                            root.setLiveNodePos(Number(modelData.id), nodeItem.x, nodeItem.y)
                        }
                        onReleased: function(mouse) {
                            root.nodeDragActive = false
                            root.draggingNodeId = 0
                            root.editor.moveNode(modelData.id, nodeItem.x, nodeItem.y)
                            root.clearLiveNodePos(Number(modelData.id))
                        }
                        onCanceled: {
                            root.nodeDragActive = false
                            root.draggingNodeId = 0
                            nodeItem.syncFromModel()
                            root.clearLiveNodePos(Number(modelData.id))
                        }
                    }
                }
            }

        }

        Label {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 8
            wrapMode: Text.WordWrap
            text: root.wiringActive
                  ? (root.wireHint.length > 0
                     ? root.wireHint
                     : qsTr("① 从橙色端口拖到目标左侧黄点松开（或再点左侧黄点）— Esc 取消"))
                  : (root.editor.statusMessage && root.editor.statusMessage !== "OK"
                     ? root.editor.statusMessage
                     : qsTr("连线：按住右侧黄点拖到左侧黄点 | 或右点→左点各点一次 | Ctrl+左点断开 | 拖拽：按住底部条移动 | 仅一个元件时自动串联 WE→元件→CE+RE"))
            font.pixelSize: Theme.fontSizeSmall || 12
            color: root.wiringActive ? "#B45309"
                  : (root.editor.circuitValid ? Theme.textSecondary : (Theme.errorColor || "#B91C1C"))
        }

        Shortcut {
            sequence: "Escape"
            enabled: root.wiringActive
            onActivated: {
                root.cancelWiring()
                root.wireHint = ""
            }
        }
    }
}
