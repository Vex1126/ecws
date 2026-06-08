pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.EIS 1.0
import "." as EisComp

/**
 * Circuit editor — DearEIS layout: Diagram (sidebar + canvas + CDC dock) | Parameters.
 */
Popup {
    id: root

    signal accepted(string cdc)
    signal rejected()

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 0

    property string initialCdc: ""
    property bool hasExperimentalData: false
    property var previewDataRows: []
    /** When true, use dark chrome (EIS workspace shell). */
    property bool darkTheme: false

    readonly property var editor: EisService.circuitEditor

    EisComp.EisCircuitEditorStyle {
        id: deStyle
        darkTheme: root.darkTheme
    }
    readonly property var de: deStyle
    readonly property real uiScale: deStyle.uiScale
    readonly property int dialogWidth: Math.round(1080 * uiScale)
    readonly property int dialogHeight: Math.round(700 * uiScale)

    width: Math.min(dialogWidth, (parent ? parent.width : dialogWidth) - 24)
    height: Math.min(dialogHeight, (parent ? parent.height : dialogHeight) - 24)
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - height) / 2) : 0

    property bool _acceptedViaOk: false

    Overlay.modal: Rectangle { color: "#99000000" }

    background: Rectangle {
        color: root.de.windowBg
        border.color: root.de.border
        border.width: 1
        radius: root.de.radius
    }

    function acceptedCdcText() {
        if (root.editor.parametersReady && root.editor.extendedCdc.length > 0)
            return root.editor.extendedCdc
        return root.editor.basicCdc
    }

    function flatPaletteEntries() {
        var out = []
        var entries = root.editor.elementPaletteEntries() || []
        for (var i = 0; i < entries.length; ++i) {
            var e = entries[i]
            var sym = e.symbol || ""
            var name = e.name || e.description || sym
            out.push({
                symbol: sym,
                name: name,
                description: e.description || "",
                is_container: !!e.is_container,
                inner_cdc: e.inner_cdc || "R"
            })
        }
        return out
    }

    function addPaletteEntry(entry, cx, cy) {
        if (entry.is_container) {
            var inner = entry.inner_cdc || "R"
            if (inner.length > 0 && inner[0] !== "[")
                inner = "[" + inner + "]"
            root.editor.addContainer(inner, cx, cy)
        } else {
            root.editor.addElement(entry.symbol, cx, cy)
        }
    }

    function elementDescription(sym) {
        if (!sym)
            return ""
        var tlm = root.editor.tlmHelpForSymbol(sym)
        for (var i = 0; i < flatPaletteEntries().length; ++i) {
            var e = flatPaletteEntries()[i]
            if (e.symbol === sym) {
                var line = e.name !== e.symbol ? (e.symbol + ": " + e.name) : sym
                return tlm.length > 0 ? (line + "\n" + tlm) : line
            }
        }
        return sym
    }

    onOpened: {
        root._acceptedViaOk = false
        root.editor.reloadUserDefinedElements()
        cdcBar.cdcText = root.initialCdc || ""
        root.editor.setPreviewDataRows(root.previewDataRows || [])
        root.editor.setNumPerDecade(10)
        root.editor.loadFromCdc(cdcBar.cdcText)
        mainTabBar.currentIndex = 0
        sidebarTabBar.currentIndex = 0
    }

    Connections {
        target: root.editor
        function onGraphChanged() {
            if (mainTabBar.currentIndex === 0)
                cdcBar.cdcText = root.editor.basicCdc
        }
    }

    onClosed: {
        if (!root._acceptedViaOk)
            root.rejected()
        root._acceptedViaOk = false
        if (circuitCanvas)
            circuitCanvas.linkFromId = 0
    }

    Shortcut {
        sequences: ["Ctrl+Tab"]
        context: Qt.WindowShortcut
        enabled: root.opened
        onActivated: mainTabBar.currentIndex = 1 - mainTabBar.currentIndex
    }
    Shortcut {
        sequences: ["Delete", "Backspace"]
        context: Qt.WindowShortcut
        enabled: root.opened && mainTabBar.currentIndex === 0
        onActivated: {
            if (root.editor.removeSelectedNodes() > 0)
                return
            var id = root.editor.selectedNodeId
            if (id === 0)
                return
            var list = root.editor.nodes || []
            for (var i = 0; i < list.length; ++i) {
                if (Number(list[i].id) === Number(id)) {
                    if (list[i].kind !== "we" && list[i].kind !== "cere")
                        root.editor.removeNode(id)
                    break
                }
            }
        }
    }
    Keys.onPressed: function(event) {
        if (!root.opened || mainTabBar.currentIndex !== 0)
            return
        if (event.key !== Qt.Key_Delete && event.key !== Qt.Key_Backspace)
            return
        event.accepted = true
        if (root.editor.removeSelectedNodes() > 0)
            return
        var id = root.editor.selectedNodeId
        if (id === 0)
            return
        var list = root.editor.nodes || []
        for (var i = 0; i < list.length; ++i) {
            if (Number(list[i].id) === Number(id)) {
                if (list[i].kind !== "we" && list[i].kind !== "cere")
                    root.editor.removeNode(id)
                break
            }
        }
    }
    Shortcut {
        sequences: ["Ctrl+Return"]
        context: Qt.WindowShortcut
        enabled: root.opened && root.editor.circuitValid
        onActivated: acceptBtn.clicked()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // --- Header (DearEIS title row) ---
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            color: root.de.panelBg
            border.color: root.de.border
            border.width: 1

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                Label {
                    text: qsTr("电路编辑器")
                    font.pixelSize: root.de.fontTitle
                    font.weight: Font.Medium
                    color: root.de.text
                }
                Item { Layout.fillWidth: true }
                Label {
                    visible: root.editor.circuitValid && root.editor.parametersReady
                    text: qsTr("C++ 阻抗")
                    font.pixelSize: root.de.fontSmall
                    color: root.de.ok
                }
            }
        }

        TabBar {
            id: mainTabBar
            Layout.fillWidth: true
            background: Rectangle { color: root.de.panelBg }

            TabButton {
                text: qsTr("电路图")
                width: implicitWidth + 20
                contentItem: Label {
                    text: parent.text
                    color: parent.checked ? root.de.text : root.de.textDim
                    horizontalAlignment: Text.AlignHCenter
                    font.pixelSize: root.de.fontBody
                }
                background: Rectangle {
                    color: parent.checked ? root.de.canvasBg : "transparent"
                    border.color: parent.checked ? root.de.accent : "transparent"
                    border.width: parent.checked ? 2 : 0
                }
            }
            TabButton {
                text: qsTr("参数")
                width: implicitWidth + 20
                enabled: root.editor.circuitValid
                contentItem: Label {
                    text: parent.text
                    color: parent.checked ? root.de.text : root.de.textDim
                    horizontalAlignment: Text.AlignHCenter
                    font.pixelSize: root.de.fontBody
                }
                background: Rectangle {
                    color: parent.checked ? root.de.canvasBg : "transparent"
                    border.color: parent.checked ? root.de.accent : "transparent"
                    border.width: parent.checked ? 2 : 0
                }
            }
        }

        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: mainTabBar.currentIndex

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
                        color: root.de.panelBg
                        border.color: root.de.border
                        border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 6
                            spacing: 6

                            TabBar {
                                id: sidebarTabBar
                                Layout.fillWidth: true
                                background: Rectangle { color: "transparent" }
                                TabButton {
                                    text: qsTr("元件")
                                    width: implicitWidth + 12
                                    contentItem: Label {
                                        text: parent.text
                                        color: parent.checked ? root.de.text : root.de.textDim
                                        font.pixelSize: root.de.fontSmall
                                    }
                                }
                                TabButton {
                                    text: qsTr("节点")
                                    width: implicitWidth + 12
                                    contentItem: Label {
                                        text: parent.text
                                        color: parent.checked ? root.de.text : root.de.textDim
                                        font.pixelSize: root.de.fontSmall
                                    }
                                }
                            }

                            StackLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                currentIndex: sidebarTabBar.currentIndex

                                // Elements list (DearEIS scroll list)
                                ColumnLayout {
                                    spacing: 4
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Label {
                                            Layout.fillWidth: true
                                            text: qsTr("元件")
                                            font.pixelSize: root.de.fontSmall
                                            color: root.de.textDim
                                        }
                                        ToolButton {
                                            implicitWidth: 28
                                            implicitHeight: 28
                                            text: "↻"
                                            ToolTip.visible: hovered
                                            ToolTip.text: root.editor.userElementsHint
                                            onClicked: root.editor.reloadUserDefinedElements()
                                        }
                                    }
                                    ScrollView {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        clip: true
                                        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                                        Column {
                                            width: parent.width
                                            spacing: 1
                                            Repeater {
                                                model: root.flatPaletteEntries()
                                                delegate: Rectangle {
                                                    required property var modelData
                                                    width: parent.width
                                                    height: root.de.paletteRowHeight
                                                    radius: 2
                                                    color: paletteMouse.containsMouse
                                                           ? (root.de.darkTheme ? "#3d4a5c" : "#E8F4FC")
                                                           : "transparent"
                                                    readonly property string elementSymbol: String(modelData.symbol || "")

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
                                                        font.pixelSize: root.de.paletteFontSize
                                                        color: paletteMouse.containsMouse ? root.de.text : root.de.textDim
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
                                                            root.addPaletteEntry(modelData, cx, cy)
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                    Label {
                                        Layout.fillWidth: true
                                        wrapMode: Text.WordWrap
                                        font.pixelSize: root.de.fontSmall
                                        color: root.de.textMuted
                                        text: qsTr("连线：先点节点右侧蓝点（输出），再点目标左侧蓝点（输入）。Ctrl+左侧蓝点可断开。")
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 4
                                        EisComp.EisCircuitEditorButton {
                                            Layout.fillWidth: true
                                            style: root.de
                                            compact: true
                                            text: qsTr("添加节点")
                                            onClicked: root.editor.addDummy(
                                                circuitCanvas.contentWidth / 2 - circuitCanvas.nodeWidth / 2,
                                                circuitCanvas.contentHeight / 2 - circuitCanvas.nodeHeight / 2)
                                        }
                                        EisComp.EisCircuitEditorButton {
                                            Layout.fillWidth: true
                                            style: root.de
                                            compact: true
                                            text: qsTr("重排节点")
                                            onClicked: root.editor.rearrangeNodes()
                                        }
                                    }
                                }

                                // Node inspector
                                ColumnLayout {
                                    spacing: 6
                                    property var selectedNode: {
                                        var id = root.editor.selectedNodeId
                                        if (id === 0)
                                            return null
                                        var list = root.editor.nodes || []
                                        for (var i = 0; i < list.length; ++i) {
                                            if (Number(list[i].id) === Number(id))
                                                return list[i]
                                        }
                                        return null
                                    }

                                    Label {
                                        text: selectedNode
                                              ? qsTr("Node: %1").arg(selectedNode.label || selectedNode.symbol)
                                              : qsTr("Select a node on the diagram")
                                        wrapMode: Text.WordWrap
                                        font.pixelSize: root.de.fontSmall
                                        color: root.de.textDim
                                        Layout.fillWidth: true
                                    }

                                    TextField {
                                        id: nodeLabelField
                                        Layout.fillWidth: true
                                        visible: selectedNode
                                        readOnly: !selectedNode
                                                 || selectedNode.kind === "we"
                                                 || selectedNode.kind === "cere"
                                        text: selectedNode ? (selectedNode.label || "") : ""
                                        placeholderText: qsTr("Label")
                                        font.pixelSize: root.de.fontSmall
                                        color: root.de.text
                                        onEditingFinished: {
                                            if (selectedNode && !readOnly)
                                                root.editor.setNodeLabel(selectedNode.id, text)
                                        }
                                        background: Rectangle {
                                            color: root.de.canvasBg
                                            border.color: root.de.border
                                            radius: root.de.radius
                                        }
                                    }

                                    TextField {
                                        id: containerInnerCdcField
                                        Layout.fillWidth: true
                                        visible: selectedNode && selectedNode.kind === "container"
                                        placeholderText: qsTr("Inner CDC e.g. [RC]")
                                        text: selectedNode && selectedNode.innerCdc ? selectedNode.innerCdc : ""
                                        font.pixelSize: root.de.fontSmall
                                        color: root.de.text
                                        Connections {
                                            target: root.editor
                                            function onGraphChanged() {
                                                if (selectedNode && selectedNode.kind === "container")
                                                    containerInnerCdcField.text = selectedNode.innerCdc || ""
                                            }
                                        }
                                        onEditingFinished: {
                                            if (selectedNode)
                                                root.editor.setContainerInnerCdc(selectedNode.id, text)
                                        }
                                        background: Rectangle {
                                            color: root.de.canvasBg
                                            border.color: root.de.border
                                            radius: root.de.radius
                                        }
                                    }

                                    EisComp.EisCircuitEditorButton {
                                        Layout.fillWidth: true
                                        visible: selectedNode && selectedNode.kind === "container"
                                        style: root.de
                                        compact: true
                                        text: qsTr("Edit subcircuit…")
                                        onClicked: {
                                            containerSubcircuitDialog.containerNodeId = selectedNode.id
                                            containerSubcircuitDialog.open()
                                        }
                                    }

                                    RowLayout {
                                        visible: selectedNode
                                                 && (selectedNode.kind === "element"
                                                     || selectedNode.kind === "container")
                                        Layout.fillWidth: true
                                        Label {
                                            Layout.fillWidth: true
                                            text: selectedNode ? selectedNode.symbol : ""
                                            color: root.de.textDim
                                            font.pixelSize: root.de.fontSmall
                                        }
                                        ToolButton {
                                            text: "?"
                                            ToolTip.visible: hovered
                                            ToolTip.text: root.elementDescription(
                                                selectedNode ? selectedNode.symbol : "")
                                        }
                                    }

                                    EisComp.EisCircuitEditorButton {
                                        Layout.fillWidth: true
                                        visible: selectedNode
                                        style: root.de
                                        compact: true
                                        text: qsTr("Delete node")
                                        enabled: selectedNode
                                                 && selectedNode.kind !== "we"
                                                 && selectedNode.kind !== "cere"
                                        onClicked: {
                                            if (root.editor.removeSelectedNodes() === 0
                                                    && root.editor.selectedNodeId !== 0)
                                                root.editor.removeNode(root.editor.selectedNodeId)
                                        }
                                    }
                                    EisComp.EisCircuitEditorButton {
                                        Layout.fillWidth: true
                                        visible: selectedNode && selectedNode.hasInput
                                        style: root.de
                                        compact: true
                                        text: qsTr("Disconnect input")
                                        onClicked: {
                                            var links = root.editor.links || []
                                            for (var i = 0; i < links.length; ++i) {
                                                if (links[i].to === selectedNode.id) {
                                                    root.editor.disconnectNodes(links[i].from, links[i].to)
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

                    // --- Canvas ---
                    EisComp.EisCircuitEditorCanvas {
                        id: circuitCanvas
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        darkTheme: root.darkTheme
                        accentColor: root.de.accent
                        uiScale: root.uiScale
                    }
                }

                // --- CDC dock ---
                EisComp.EisCircuitEditorCdcBar {
                    id: cdcBar
                    Layout.fillWidth: true
                    editor: root.editor
                    style: root.de
                }

                // --- Actions (DearEIS bottom-right) ---
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 48
                    Layout.rightMargin: 12
                    Layout.leftMargin: 12
                    spacing: 8
                    Item { Layout.fillWidth: true }
                    EisComp.EisCircuitEditorButton {
                        style: root.de
                        text: qsTr("Cancel")
                        onClicked: root.close()
                    }
                    EisComp.EisCircuitEditorButton {
                        id: acceptBtn
                        style: root.de
                        primary: true
                        text: root.editor.circuitValid ? qsTr("接受电路") : qsTr("无效电路")
                        enabled: root.editor.circuitValid
                        onClicked: {
                            if (!root.editor.circuitValid)
                                return
                            root._acceptedViaOk = true
                            root.accepted(root.acceptedCdcText())
                            root.close()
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
                    color: root.de.panelBg
                    border.color: root.de.border
                    border.width: 1
                    EisComp.EisCircuitEditorParametersPanel {
                        anchors.fill: parent
                        anchors.margins: 8
                        darkTheme: root.darkTheme
                        uiScale: root.uiScale
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: root.de.canvasBg
                    border.color: root.de.border
                    border.width: 1
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 6
                        RowLayout {
                            Layout.fillWidth: true
                            Label {
                                Layout.fillWidth: true
                                text: root.editor.previewBusy
                                      ? qsTr("Computing preview…")
                                      : (root.editor.circuitValid && root.editor.parametersReady
                                         ? qsTr("Preview (C++)")
                                         : "")
                                font.pixelSize: root.de.fontSmall
                                color: root.de.textDim
                            }
                            CheckBox {
                                text: qsTr("Admittance Y")
                                font.pixelSize: root.de.fontSmall
                                checked: root.editor.useAdmittanceUnits
                                onToggled: root.editor.useAdmittanceUnits = checked
                            }
                        }
                        EisComp.EisPlotPanel {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            rows: root.editor.dataPreviewRows
                            overlayRows: root.editor.simPreviewRows
                            overlayLegend: qsTr("Simulation")
                            useAdmittance: root.editor.useAdmittanceUnits
                            plotDataReady: root.editor.dataPreviewRows.length > 0
                                           || root.editor.simPreviewRows.length > 0
                            includeResidualsTab: false
                            showFrequency: false
                            maxPlotPoints: 400
                            emptyPlotMessage: root.hasExperimentalData
                                ? qsTr("Adjust parameters to preview")
                                : qsTr("No data: default frequency grid")
                        }
                    }
                }
            }
        }
    }

    EisComp.EisCircuitSubcircuitDialog {
        id: containerSubcircuitDialog
        parent: root
        containerNodeId: 0
        onAccepted: {
            if (containerInnerCdcField.visible && root.editor.selectedNodeId > 0) {
                var list = root.editor.nodes || []
                for (var i = 0; i < list.length; ++i) {
                    if (list[i].id === root.editor.selectedNodeId) {
                        containerInnerCdcField.text = list[i].innerCdc || ""
                        break
                    }
                }
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: root.editor.subcircuitEditActive && !containerSubcircuitDialog.opened
        color: "#80000000"
        z: 100
    }
}
