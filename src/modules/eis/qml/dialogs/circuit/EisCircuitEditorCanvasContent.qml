import QtQuick
import QtQuick.Controls
import qtbase
import "../../shared/EisCircuitWirePaint.js" as WirePaint

Item {
    id: contentRoot
    required property var host

    Rectangle {
        anchors.fill: parent
        color: host.darkTheme ? "#1f1f24" : "#F8FAFD"
        border.color: host.darkTheme ? "#3f3f48" : "#D5DEE8"
        border.width: 1
        radius: Theme.radiusSmall || 4

        Flickable {
            id: flick
            anchors.fill: parent
            anchors.margins: 4
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            interactive: !host.wiringActive && !host.nodeDragActive
            pressDelay: 0
            contentWidth: host.contentWidth
            contentHeight: host.contentHeight

            DropArea {
                z: -10
                width: flick.contentWidth
                height: flick.contentHeight
                enabled: !host.wiringActive
                keys: ["application/x-eis-element-symbol"]
                onDropped: function(drop) {
                    var sym = drop.getDataAsString("application/x-eis-element-symbol")
                    if (!sym || sym.length === 0)
                        return
                    var nx = drop.x - host.nodeWidth / 2
                    var ny = drop.y - host.nodeHeight / 2
                    if (sym === "Ctr")
                        host.editor.addContainer("R", Math.max(0, nx), Math.max(0, ny))
                    else
                        host.editor.addElement(sym, Math.max(0, nx), Math.max(0, ny))
                }
            }

            // --- committed links + preview wire (orthogonal links with rounded corners) ---
            Canvas {
                id: linksCanvas
                z: 1
                width: flick.contentWidth
                height: flick.contentHeight
                antialiasing: true

                onPaint: {
                    var ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    var _epoch = host.livePosEpoch
                    var _graphEpoch = host.graphEpoch
                    var links = host.displayLinks
                    var wireColor = host.darkTheme ? "#9ca3af" : host.accentColor
                    var lineW = host.wireWidth
                    WirePaint.paintEdgeList(
                        ctx,
                        links,
                        function(id) {
                            var n = host.findNodeById(id)
                            if (!n)
                                return null
                            var pos = host.nodePosition(n)
                            return { x: pos.x, y: pos.y, kind: n.kind, label: n.label }
                        },
                        function(nodeY) { return host.portCenterY(nodeY) },
                        host.nodeWidth,
                        host.nodeFooterHeight * 0.7,
                        wireColor,
                        lineW,
                        host.uiScale,
                        4,
                        false)
                    if (host.wiringActive && host.linkFromId !== 0) {
                        var previewFrom = host.findNodeById(host.linkFromId)
                        host.paintWire(ctx,
                                       host.portCenter(previewFrom, true),
                                       { x: host.wireEndX, y: host.wireEndY },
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
                    target: host.editor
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
                    var _epoch = host.graphEpoch
                    return host.editor.nodes
                }
                z: 2

                delegate: Item {
                    id: nodeItem
                    required property var modelData
                    required property int index

                    width: host.nodeWidth
                    height: host.nodeHeight

                    property real dragAnchorX: 0
                    property real dragAnchorY: 0
                    property real dragOriginX: 0
                    property real dragOriginY: 0

                    function syncFromModel() {
                        if (host.nodeDragActive && Number(host.draggingNodeId) === Number(modelData.id))
                            return
                        nodeItem.x = Number(modelData.x)
                        nodeItem.y = Number(modelData.y)
                    }

                    Component.onCompleted: nodeItem.syncFromModel()
                    onModelDataChanged: nodeItem.syncFromModel()

                    Connections {
                        target: host.editor
                        function onGraphChanged() {
                            nodeItem.syncFromModel()
                        }
                    }

                    Item {
                        id: nodeVisual
                        anchors.fill: parent
                        z: 0

                        readonly property bool nodeSelected: {
                            var _sel = host.selectionRevision
                            return host.isNodeSelected(modelData.id)
                        }
                        readonly property color borderColor: host.nodeBorderColor(
                            modelData.kind, modelData.invalid, nodeSelected)
                        readonly property int borderWidth: host.nodeBorderWidth(nodeSelected)

                        Rectangle {
                            id: nodeBody
                            anchors.fill: parent
                            radius: host.nodeCornerRadius
                            color: host.nodeHeaderBottomColor(modelData.kind, modelData.invalid)
                            clip: true

                            Rectangle {
                                id: headerBand
                                width: parent.width
                                height: parent.height * host.headerRatio
                                gradient: Gradient {
                                    orientation: Gradient.Vertical
                                    GradientStop {
                                        position: 0
                                        color: host.nodeHeaderTopColor(modelData.kind, modelData.invalid)
                                    }
                                    GradientStop {
                                        position: 1
                                        color: host.nodeHeaderBottomColor(modelData.kind, modelData.invalid)
                                    }
                                }
                            }

                            Rectangle {
                                id: footerBand
                                width: parent.width
                                height: parent.height - headerBand.height
                                y: headerBand.height
                                color: {
                                    var _sel = host.selectionRevision
                                    if (modelData.invalid)
                                        return host.darkTheme ? "#7f1d1d" : "#FCA5A5"
                                    if (nodeVisual.nodeSelected)
                                        return host.accentColor
                                    return host.darkTheme ? "#52525b" : "#E2E8F0"
                                }
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: (headerBand.height - height) / 2
                                width: parent.width - 4
                                horizontalAlignment: Text.AlignHCenter
                                text: {
                                    if (modelData.kind === "container") {
                                        var sym = modelData.symbol || ""
                                        if (sym.length > 0 && sym !== "Ctr")
                                            return modelData.label || sym
                                        if (modelData.innerCdc) {
                                            var inner = modelData.innerCdc
                                            if (inner.length > 0 && inner[0] === "[")
                                                inner = inner.substring(1, inner.length - 1)
                                            return inner.length > 0 ? ("Ctr\n" + inner) : "Ctr"
                                        }
                                        return "Ctr"
                                    }
                                    return modelData.label || ""
                                }
                                font.pixelSize: host.nodeLabelFontSize
                                color: host.darkTheme ? "#ececf0" : Theme.textPrimary
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: host.nodeCornerRadius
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
                        height: host.nodeHeaderHeight
                        enabled: !host.wiringActive
                        preventStealing: true
                        cursorShape: Qt.SizeAllCursor
                        drag.target: nodeItem
                        drag.axis: Drag.XAndYAxis
                        drag.minimumX: 0
                        drag.maximumX: Math.max(0, flick.contentWidth - nodeItem.width)
                        drag.minimumY: 0
                        drag.maximumY: Math.max(0, flick.contentHeight - nodeItem.height)
                        drag.threshold: 0
                        drag.smoothed: false
                        onPressed: function(mouse) {
                            host.editor.selectNode(modelData.id, mouse.modifiers & Qt.ControlModifier)
                            host.nodeDragActive = true
                            host.draggingNodeId = Number(modelData.id)
                            host.setLiveNodePos(Number(modelData.id), nodeItem.x, nodeItem.y)
                        }
                        onPositionChanged: function(mouse) {
                            if (!headerSelect.pressed)
                                return
                            host.setLiveNodePos(Number(modelData.id), nodeItem.x, nodeItem.y)
                        }
                        onReleased: function(mouse) {
                            host.nodeDragActive = false
                            host.draggingNodeId = 0
                            host.editor.moveNode(modelData.id, nodeItem.x, nodeItem.y)
                            host.clearLiveNodePos(Number(modelData.id))
                        }
                        onCanceled: {
                            host.nodeDragActive = false
                            host.draggingNodeId = 0
                            nodeItem.syncFromModel()
                            host.clearLiveNodePos(Number(modelData.id))
                        }
                    }

                    Rectangle {
                        visible: modelData.hasInput
                        width: host.portSize
                        height: host.portSize
                        radius: width / 2
                        x: -host.portSize / 2
                        y: host.nodeHeaderHeight + (host.nodeFooterHeight - height) / 2
                        z: 10
                        color: "#EAB308"
                        border.color: "#FFFFFF"
                        border.width: 1.5
                        ToolTip.visible: inPortMa.containsMouse
                        ToolTip.text: qsTr("输入端口：连线模式下点此或拖入此处；Ctrl+点击断开")
                        MouseArea {
                            id: inPortMa
                            anchors.centerIn: parent
                            width: host.wiringActive ? host.portHit * 3 : host.portHit
                            height: host.wiringActive ? host.portHit * 3 : host.portHit
                            hoverEnabled: true
                            preventStealing: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: function(mouse) {
                                mouse.accepted = true
                                if (host.linkFromId !== 0 && !(mouse.modifiers & Qt.ControlModifier))
                                    host.finishWiring(Number(modelData.id))
                            }
                            onClicked: function(mouse) {
                                mouse.accepted = true
                                if (mouse.modifiers & Qt.ControlModifier) {
                                    if (host.linkFromId !== 0) {
                                        host.editor.disconnectNodes(host.linkFromId, modelData.id)
                                        host.cancelWiring()
                                    } else {
                                        var links = host.displayLinks
                                        var toId = Number(modelData.id)
                                        for (var i = 0; i < links.length; ++i) {
                                            if (Number(links[i].to) === toId) {
                                                host.editor.disconnectNodes(links[i].from, links[i].to)
                                                break
                                            }
                                        }
                                    }
                                    return
                                }
                                if (host.linkFromId !== 0)
                                    host.finishWiring(Number(modelData.id))
                            }
                            onReleased: function(mouse) {
                                mouse.accepted = true
                                if (host.wiringActive && host.linkFromId !== 0
                                        && !(mouse.modifiers & Qt.ControlModifier))
                                    host.finishWiring(Number(modelData.id))
                            }
                        }
                    }

                    Rectangle {
                        visible: modelData.hasOutput
                        width: host.portSize
                        height: host.portSize
                        radius: width / 2
                        x: parent.width - host.portSize / 2
                        y: host.nodeHeaderHeight + (host.nodeFooterHeight - height) / 2
                        z: 10
                        color: Number(host.linkFromId) === Number(modelData.id)
                               ? "#F59E0B"
                               : "#EAB308"
                        border.color: "#FFFFFF"
                        border.width: 1.5
                        ToolTip.visible: outPortMa.containsMouse
                        ToolTip.text: qsTr("输出端口：按住拖到目标左侧黄点")
                        MouseArea {
                            id: outPortMa
                            anchors.centerIn: parent
                            width: host.portHit
                            height: host.portHit
                            hoverEnabled: true
                            preventStealing: true
                            cursorShape: Qt.CrossCursor
                            onPressed: function(mouse) {
                                mouse.accepted = true
                                host.beginWiring(Number(modelData.id))
                                var mapped = host.mapToContentCoords(outPortMa, mouse.x, mouse.y)
                                host.wireEndX = mapped.x
                                host.wireEndY = mapped.y
                            }
                            onPositionChanged: function(mouse) {
                                if (!host.wiringActive
                                        || Number(host.linkFromId) !== Number(modelData.id))
                                    return
                                var mapped = host.mapToContentCoords(outPortMa, mouse.x, mouse.y)
                                host.wireEndX = mapped.x
                                host.wireEndY = mapped.y
                            }
                            onReleased: function(mouse) {
                                mouse.accepted = true
                                if (!host.wiringActive
                                        || Number(host.linkFromId) !== Number(modelData.id))
                                    return
                                var mapped = host.mapToContentCoords(outPortMa, mouse.x, mouse.y)
                                host.wireEndX = mapped.x
                                host.wireEndY = mapped.y
                                host.finishWiringAtCanvas(mapped.x, mapped.y)
                            }
                            onClicked: function(mouse) {
                                mouse.accepted = true
                                if (Number(host.linkFromId) !== Number(modelData.id))
                                    host.beginWiring(Number(modelData.id))
                            }
                        }
                    }

                    MouseArea {
                        id: footerDrag
                        z: 2
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: host.nodeFooterHeight
                        enabled: !host.wiringActive
                        preventStealing: true
                        cursorShape: Qt.SizeAllCursor
                        drag.target: nodeItem
                        drag.axis: Drag.XAndYAxis
                        drag.minimumX: 0
                        drag.maximumX: Math.max(0, flick.contentWidth - nodeItem.width)
                        drag.minimumY: 0
                        drag.maximumY: Math.max(0, flick.contentHeight - nodeItem.height)
                        drag.threshold: 0
                        drag.smoothed: false
                        onPressed: function(mouse) {
                            host.editor.selectNode(modelData.id, mouse.modifiers & Qt.ControlModifier)
                            host.nodeDragActive = true
                            host.draggingNodeId = Number(modelData.id)
                            host.setLiveNodePos(Number(modelData.id), nodeItem.x, nodeItem.y)
                        }
                        onPositionChanged: function(mouse) {
                            if (!footerDrag.pressed)
                                return
                            host.setLiveNodePos(Number(modelData.id), nodeItem.x, nodeItem.y)
                        }
                        onReleased: function(mouse) {
                            host.nodeDragActive = false
                            host.draggingNodeId = 0
                            host.editor.moveNode(modelData.id, nodeItem.x, nodeItem.y)
                            host.clearLiveNodePos(Number(modelData.id))
                        }
                        onCanceled: {
                            host.nodeDragActive = false
                            host.draggingNodeId = 0
                            nodeItem.syncFromModel()
                            host.clearLiveNodePos(Number(modelData.id))
                        }
                    }
                }
            }

        }

        // 空电路时显示完整使用说明（参考 DearEIS clear_node_window(add_info=True)）
        Label {
            anchors.centerIn: parent
            visible: !host.wiringActive
                     && (!host.editor.nodes || host.editor.nodes.length === 0)
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: Theme.fontSizeSmall || 12
            color: host.darkTheme ? "#9ca3af" : (Theme.textSecondary || "#64748B")
            text: qsTr("画布为空 — 如何使用电路编辑器\n\n• 切到左侧「元件」标签，点元件按钮或拖拽到画布添加节点\n• 或在下方 CDC 输入框直接输入 CDC 表达式（如 R(RQ)）点 Parse\n• WE / CE+RE 终端会自动出现，无需手动添加\n• 连线：右侧黄点（输出）拖到目标左侧黄点（输入）\n• 选中节点后可在「节点」标签编辑标签 / 删除节点 / 断开连线")
            width: parent.width - 60
        }

        Label {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 8
            wrapMode: Text.WordWrap
            text: host.wiringActive
                  ? (host.wireHint.length > 0
                     ? host.wireHint
                     : qsTr("① 从橙色端口拖到目标左侧黄点松开（或再点左侧黄点）— Esc 取消"))
                  : (host.editor.statusMessage && host.editor.statusMessage !== "OK"
                     ? host.editor.statusMessage
                     : qsTr("连线：按住右侧黄点拖到左侧黄点 | 或右点→左点各点一次 | Ctrl+左点断开 | 拖拽：按住底部条移动 | 仅一个元件时自动串联 WE→元件→CE+RE"))
            font.pixelSize: Theme.fontSizeSmall || 12
            color: host.wiringActive ? "#B45309"
                  : (host.editor.circuitValid ? Theme.textSecondary : (Theme.errorColor || "#B91C1C"))
        }

        Shortcut {
            sequence: "Escape"
            enabled: host.wiringActive
            onActivated: {
                host.cancelWiring()
                host.wireHint = ""
            }
        }
    }
}
