import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.EIS 1.0

Item {
    id: contentRoot
    required property var host

    function acceptCurrentCircuit() {
        acceptBtn.clicked()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // --- Header (DearEIS title row) ---
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            color: host.de.panelBg
            border.color: host.de.border
            border.width: 1

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                Label {
                    text: qsTr("电路编辑器")
                    font.pixelSize: host.de.fontTitle
                    font.weight: Font.Medium
                    color: host.de.text
                }
                Item { Layout.fillWidth: true }
                Label {
                    visible: host.editor.circuitValid && host.editor.parametersReady
                    text: qsTr("C++ 阻抗")
                    font.pixelSize: host.de.fontSmall
                    color: host.de.ok
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            color: host.de.panelBg
            border.color: host.de.border
            border.width: 1

            EisUnderlineTabBar {
                id: mainTabBar
                anchors.fill: parent
                anchors.leftMargin: 14
                tabs: [qsTr("电路图"), qsTr("参数")]
                currentIndex: host.mainTabIndex
                tabEnabled: [true, host.editor.circuitValid]
                labelFontPixelSize: host.de.fontBody
                onTabClicked: function(index) { host.mainTabIndex = index }
            }
        }

        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: host.mainTabIndex

            // ================= Diagram =================
            ColumnLayout {
                spacing: 0
                Layout.fillWidth: true
                Layout.fillHeight: true

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 0

                    // --- Left rail (Elements | Node) ---
                    Rectangle {
                        Layout.preferredWidth: 200
                        Layout.fillHeight: true
                        color: host.de.panelBg
                        border.color: host.de.border
                        border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 6
                            spacing: 6

                            EisUnderlineTabBar {
                                id: sidebarTabBar
                                Layout.fillWidth: true
                                Layout.preferredHeight: 36
                                tabs: [qsTr("元件"), qsTr("节点")]
                                currentIndex: host.sidebarTabIndex
                                labelFontPixelSize: host.de.fontSmall
                                barHeight: 36
                                tabMinWidth: 56
                                tabSpacing: 8
                                tabHorizontalPadding: 8
                                onTabClicked: function(index) { host.sidebarTabIndex = index }
                            }

                            StackLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                currentIndex: host.sidebarTabIndex

                                // Elements list (DearEIS scroll list)
                                Item {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true

                                    ColumnLayout {
                                        anchors.fill: parent
                                        spacing: 4

                                        RowLayout {
                                            Layout.fillWidth: true
                                            Label {
                                                Layout.fillWidth: true
                                                text: qsTr("元件")
                                                font.pixelSize: host.de.fontSmall
                                                color: host.de.textDim
                                            }
                                            ToolButton {
                                                implicitWidth: 28
                                                implicitHeight: 28
                                                text: "↻"
                                                ToolTip.visible: hovered
                                                ToolTip.text: host.editor.userElementsHint
                                                onClicked: host.editor.reloadUserDefinedElements()
                                            }
                                        }

                                        Item {
                                            Layout.fillWidth: true
                                            Layout.fillHeight: true
                                            Layout.minimumHeight: 48

                                            Flickable {
                                                id: paletteFlick
                                                anchors.fill: parent
                                                clip: true
                                                boundsBehavior: Flickable.StopAtBounds
                                                flickableDirection: Flickable.VerticalFlick
                                                contentWidth: width
                                                contentHeight: paletteColumn.height

                                                Column {
                                                    id: paletteColumn
                                                    width: paletteFlick.width
                                                    spacing: 1
                                                    Repeater {
                                                        model: host.flatPaletteEntries()
                                                        delegate: Rectangle {
                                                            required property var modelData
                                                            width: paletteColumn.width
                                                            height: host.de.paletteRowHeight
                                                            radius: 2
                                                            color: paletteMouse.containsMouse
                                                                   ? (host.de.darkTheme ? "#3d4a5c" : "#E8F4FC")
                                                                   : "transparent"
                                                            readonly property string elementSymbol: String(modelData.symbol || "")

                                                            ToolTip.visible: paletteMouse.containsMouse
                                                            ToolTip.delay: 400
                                                            ToolTip.text: host.elementDescription(elementSymbol)

                                                            Drag.active: paletteMouse.drag.active
                                                            Drag.dragType: Drag.Automatic
                                                            Drag.mimeData: {
                                                                "application/x-eis-element-symbol": elementSymbol
                                                            }

                                                            Label {
                                                                anchors.fill: parent
                                                                anchors.leftMargin: 6
                                                                anchors.rightMargin: 4
                                                                text: modelData.symbol + ": " + modelData.name
                                                                font.pixelSize: host.de.paletteFontSize
                                                                color: paletteMouse.containsMouse ? host.de.text : host.de.textDim
                                                                verticalAlignment: Text.AlignVCenter
                                                                elide: Text.ElideRight
                                                            }

                                                            MouseArea {
                                                                id: paletteMouse
                                                                anchors.fill: parent
                                                                hoverEnabled: true
                                                                onClicked: {
                                                                    var cx = circuitCanvas.contentWidth / 2 - circuitCanvas.nodeWidth / 2
                                                                    var cy = circuitCanvas.contentHeight / 2 - circuitCanvas.nodeHeight / 2
                                                                    host.addPaletteEntry(modelData, cx, cy)
                                                                }
                                                            }
                                                        }
                                                    }
                                                }

                                                ScrollBar.vertical: ScrollBar {
                                                    policy: paletteFlick.contentHeight > paletteFlick.height
                                                            ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                                                }
                                            }
                                        }

                                        Label {
                                            Layout.fillWidth: true
                                            wrapMode: Text.WordWrap
                                            font.pixelSize: host.de.fontSmall
                                            color: host.de.textMuted
                                            text: qsTr("连线：先点节点右侧蓝点（输出），再点目标左侧蓝点（输入）。Ctrl+左侧蓝点可断开。")
                                        }
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 4
                                            EisCircuitEditorButton {
                                                Layout.fillWidth: true
                                                style: host.de
                                                compact: true
                                                text: qsTr("添加节点")
                                                onClicked: host.editor.addDummy(
                                                    circuitCanvas.contentWidth / 2 - circuitCanvas.nodeWidth / 2,
                                                    circuitCanvas.contentHeight / 2 - circuitCanvas.nodeHeight / 2)
                                            }
                                            EisCircuitEditorButton {
                                                Layout.fillWidth: true
                                                style: host.de
                                                compact: true
                                                text: qsTr("重排节点")
                                                onClicked: host.editor.rearrangeNodes()
                                            }
                                        }
                                    }
                                }

                                // Node inspector
                                Item {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true

                                    ColumnLayout {
                                        anchors.fill: parent
                                        spacing: 6

                                    Label {
                                        text: host.selectedNode
                                              ? qsTr("Node: %1").arg(host.selectedNode.label || host.selectedNode.symbol)
                                              : qsTr("Select a node on the diagram")
                                        wrapMode: Text.WordWrap
                                        font.pixelSize: host.de.fontSmall
                                        color: host.de.textDim
                                        Layout.fillWidth: true
                                    }

                                    // 空态：无选中节点时显示完整使用说明（参考 DearEIS node_help）
                                    Label {
                                        Layout.fillWidth: true
                                        visible: !host.selectedNode
                                        text: qsTr("? How to use nodes")
                                        font.pixelSize: host.de.fontSmall
                                        font.bold: true
                                        color: host.de.textDim
                                        ToolTip.text: qsTr("节点使用说明：本区域列出电路编辑器节点的操作方式，包括添加元件、连线、断开、删除、调节参数等。鼠标悬停于下方各条目可查看详细说明。")
                                        ToolTip.visible: howToUseHover.hovered
                                        ToolTip.delay: 200
                                        HoverHandler {
                                            id: howToUseHover
                                            margin: 4
                                        }
                                    }

                                    ScrollView {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        Layout.minimumHeight: 48
                                        visible: !host.selectedNode
                                        clip: true
                                        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                                        ScrollBar.vertical.policy: ScrollBar.AsNeeded

                                        Label {
                                            width: parent.width
                                            wrapMode: Text.WordWrap
                                            font.pixelSize: host.de.fontSmall
                                            color: host.de.textMuted
                                            text: qsTr("• 可用节点编辑器搭建电路，或直接在下方 CDC 输入框解析 CDC。\n• 切到「元件」标签，点按钮或拖拽元件到画布添加元件节点。\n• 连线：按住节点右侧黄点（输出）拖到目标节点左侧黄点（输入）松开；或两侧各点一次。\n• Ctrl + 点击左侧黄点可断开该输入连线。\n• 按住节点底部条可拖动节点位置；Alt+Delete 删除选中节点。\n• WE（工作电极）与 CE+RE（对电极+参比）为终端节点，不可删除。\n• 画布下方显示电路有效性状态与 Basic / Extended CDC 输出。\n• 电路有效后，「参数」标签会出现，可在其中调节各元件初值并预览阻抗响应。")
                                        }
                                    }

                                    TextField {
                                        id: nodeLabelField
                                        Layout.fillWidth: true
                                        visible: host.selectedNode
                                        readOnly: !host.selectedNode
                                                 || host.selectedNode.kind === "we"
                                                 || host.selectedNode.kind === "cere"
                                        text: host.selectedNode ? (host.selectedNode.userLabel || "") : ""
                                        placeholderText: {
                                            if (!host.selectedNode)
                                                return qsTr("Label")
                                            var sym = host.selectedNode.symbol || ""
                                            var lb = host.selectedNode.label || ""
                                            if (sym.length > 0 && lb.indexOf(sym + "_") === 0)
                                                return lb.substring(sym.length + 1)
                                            return lb || qsTr("Label")
                                        }
                                        font.pixelSize: host.de.fontSmall
                                        color: host.de.text
                                        onEditingFinished: {
                                            if (host.selectedNode && !readOnly)
                                                host.editor.setNodeLabel(host.selectedNode.id, text)
                                        }
                                        background: Rectangle {
                                            color: host.de.canvasBg
                                            border.color: host.de.border
                                            radius: host.de.radius
                                        }
                                    }

                                    TextField {
                                        id: containerInnerCdcField
                                        Layout.fillWidth: true
                                        visible: host.selectedNode && host.selectedNode.kind === "container"
                                        placeholderText: qsTr("Inner CDC e.g. [RC]")
                                        text: host.selectedNode && host.selectedNode.innerCdc ? host.selectedNode.innerCdc : ""
                                        font.pixelSize: host.de.fontSmall
                                        color: host.de.text
                                        Connections {
                                            target: host.editor
                                            function onGraphChanged() {
                                                if (host.selectedNode && host.selectedNode.kind === "container")
                                                    containerInnerCdcField.text = host.selectedNode.innerCdc || ""
                                            }
                                        }
                                        onEditingFinished: {
                                            if (host.selectedNode)
                                                host.editor.setContainerInnerCdc(host.selectedNode.id, text)
                                        }
                                        background: Rectangle {
                                            color: host.de.canvasBg
                                            border.color: host.de.border
                                            radius: host.de.radius
                                        }
                                    }

                                    EisCircuitEditorButton {
                                        Layout.fillWidth: true
                                        visible: host.selectedNode && host.selectedNode.kind === "container"
                                        style: host.de
                                        compact: true
                                        text: qsTr("Edit subcircuit…")
                                        onClicked: {
                                            containerSubcircuitDialog.containerNodeId = host.selectedNode.id
                                            containerSubcircuitDialog.open()
                                        }
                                    }

                                    RowLayout {
                                        visible: host.selectedNode
                                                 && (host.selectedNode.kind === "element"
                                                     || host.selectedNode.kind === "container")
                                        Layout.fillWidth: true
                                        Label {
                                            Layout.fillWidth: true
                                            text: host.selectedNode ? host.selectedNode.symbol : ""
                                            color: host.de.textDim
                                            font.pixelSize: host.de.fontSmall
                                        }
                                        ToolButton {
                                            text: "?"
                                            ToolTip.visible: hovered
                                            ToolTip.text: host.elementDescription(
                                                host.selectedNode ? host.selectedNode.symbol : "")
                                        }
                                    }

                                    EisCircuitEditorButton {
                                        Layout.fillWidth: true
                                        visible: host.selectedNode
                                        style: host.de
                                        compact: true
                                        text: qsTr("Delete node")
                                        enabled: host.selectedNode
                                                 && host.selectedNode.kind !== "we"
                                                 && host.selectedNode.kind !== "cere"
                                        onClicked: {
                                            if (host.editor.removeSelectedNodes() === 0
                                                    && host.editor.selectedNodeId !== 0)
                                                host.editor.removeNode(host.editor.selectedNodeId)
                                        }
                                    }
                                    EisCircuitEditorButton {
                                        Layout.fillWidth: true
                                        visible: host.selectedNode && host.selectedNode.hasInput
                                        style: host.de
                                        compact: true
                                        text: qsTr("Disconnect input")
                                        onClicked: {
                                            var links = host.editor.links || []
                                            for (var i = 0; i < links.length; ++i) {
                                                if (links[i].to === host.selectedNode.id) {
                                                    host.editor.disconnectNodes(links[i].from, links[i].to)
                                                    break
                                                }
                                            }
                                        }
                                    }
                                    Item { Layout.fillHeight: true }
                                    }
                                }
                            }
                        }
                    }

                    // --- Canvas ---
                    EisCircuitEditorCanvas {
                        id: circuitCanvas
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        darkTheme: host.darkTheme
                        accentColor: host.de.accent
                        editorStyle: host.de
                        uiScale: host.uiScale
                    }
                }

                // --- CDC dock ---
                EisCircuitEditorCdcBar {
                    id: cdcBar
                    Layout.fillWidth: true
                    editor: host.editor
                    canvas: circuitCanvas
                    editorStyle: host.de
                }

                // --- Actions (DearEIS bottom-right) ---
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 48
                    Layout.rightMargin: 12
                    Layout.leftMargin: 12
                    spacing: 8
                    Item { Layout.fillWidth: true }
                    EisCircuitEditorButton {
                        style: host.de
                        text: qsTr("Cancel")
                        onClicked: host.close()
                    }
                    EisCircuitEditorButton {
                        id: acceptBtn
                        style: host.de
                        primary: true
                        text: host.editor.circuitValid ? qsTr("接受电路") : qsTr("无效电路")
                        enabled: host.editor.circuitValid
                        onClicked: {
                            if (!host.editor.circuitValid)
                                return
                            host._acceptedViaOk = true
                            host.accepted(host.acceptedCdcText())
                            host.close()
                        }
                    }
                }
            }

            // ================= Parameters =================
            RowLayout {
                spacing: 0
                Layout.fillWidth: true
                Layout.fillHeight: true

                Rectangle {
                    Layout.preferredWidth: 380
                    Layout.fillHeight: true
                    color: host.de.panelBg
                    border.color: host.de.border
                    border.width: 1
                    EisCircuitEditorParametersPanel {
                        anchors.fill: parent
                        anchors.margins: 8
                        darkTheme: host.darkTheme
                        uiScale: host.uiScale
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: host.de.canvasBg
                    border.color: host.de.border
                    border.width: 1
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 6
                        RowLayout {
                            Layout.fillWidth: true
                            Label {
                                Layout.fillWidth: true
                                text: host.editor.previewBusy
                                      ? qsTr("Computing preview…")
                                      : (host.editor.circuitValid && host.editor.parametersReady
                                         ? qsTr("Preview (C++)")
                                         : "")
                                font.pixelSize: host.de.fontSmall
                                color: host.de.textDim
                            }
                            CheckBox {
                                text: qsTr("Admittance Y")
                                font.pixelSize: host.de.fontSmall
                                checked: host.editor.useAdmittanceUnits
                                onToggled: host.editor.useAdmittanceUnits = checked
                            }
                        }
                        EisPlotPanel {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            // Circuit-editor preview matches DearEIS: display
                            // the calculated circuit response only. Experimental
                            // rows are used by C++ to choose frequencies, but are
                            // deliberately not passed to the plot as data series.
                            rows: []
                            overlayRows: host.editor.simPreviewRows
                            overlayLegend: qsTr("Simulation")
                            showDataSeries: false
                            useAdmittance: host.editor.useAdmittanceUnits
                            plotDataReady: host.editor.simPreviewRows.length > 0
                            includeResidualsTab: false
                            showFrequency: false
                            maxPlotPoints: 400
                            emptyPlotMessage: host.hasExperimentalData
                                ? qsTr("Adjust parameters to preview")
                                : qsTr("No data: default frequency grid")
                        }
                    }
                }
            }
        }
    }

    EisCircuitSubcircuitDialog {
        id: containerSubcircuitDialog
        containerNodeId: 0
        onAccepted: {
            if (containerInnerCdcField.visible && host.editor.selectedNodeId > 0) {
                var list = host.editor.nodes || []
                for (var i = 0; i < list.length; ++i) {
                    if (list[i].id === host.editor.selectedNodeId) {
                        containerInnerCdcField.text = list[i].innerCdc || ""
                        break
                    }
                }
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: host.editor.subcircuitEditActive && !containerSubcircuitDialog.opened
        color: "#80000000"
        z: 100
    }
}
