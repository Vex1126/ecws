pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.EIS 1.0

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

    EisCircuitEditorStyle {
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
    property int mainTabIndex: 0
    property int sidebarTabIndex: 0

    /** Node inspector — on root so Bound-mode handlers (Connections, onClicked) can read it. */
    readonly property var selectedNode: {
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

    Overlay.modal: Rectangle { color: "#99000000" }

    background: Rectangle {
        color: root.de.windowBg
        border.color: root.de.border
        border.width: 1
        radius: root.de.radius
    }

    function acceptedCdcText() {
        // The simulation settings field is the circuit topology/name. Keep
        // default parameter blocks out of it: adding a resistor should add R,
        // not R{R=1000}. Parameterized CDC remains available internally as
        // editor.extendedCdc for preview/fitting calculations.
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
                var details = e.description && e.description !== e.name
                              ? (line + "\n\n" + e.description) : line
                return tlm.length > 0 ? (details + "\n\n" + tlm) : details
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
        cdcBar.syncDisplayFromEditor(true)
        mainTabIndex = 0
        sidebarTabIndex = 0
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
        onActivated: {
            if (root.mainTabIndex === 0 && root.editor.circuitValid)
                root.mainTabIndex = 1
            else if (root.mainTabIndex === 1)
                root.mainTabIndex = 0
        }
    }
    Shortcut {
        sequences: ["Delete", "Backspace"]
        context: Qt.WindowShortcut
        enabled: root.opened && root.mainTabIndex === 0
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
    Shortcut {
        sequences: ["Ctrl+Return"]
        context: Qt.WindowShortcut
        enabled: root.opened && root.editor.circuitValid
        onActivated: dialogContent.acceptCurrentCircuit()
    }

    EisCircuitEditorDialogContent {
        id: dialogContent
        anchors.fill: parent
        host: root
    }

}
