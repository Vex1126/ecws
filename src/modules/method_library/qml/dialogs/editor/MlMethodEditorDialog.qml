import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.MethodLibrary 1.0

Popup {
    id: root

    property string methodId: ""
    property string methodName: ""
    property string methodNameEn: ""
    property string diagramId: ""
    property bool readOnly: false
    property bool sequenceMode: false
    property var paramValues: ({})

    readonly property string displayMethodName: root.methodNameEn.length > 0
                                               ? (root.methodName + " (" + root.methodNameEn + ")")
                                               : root.methodName

    signal saveRequested(var parameters)

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape
    padding: 0
    anchors.centerIn: Overlay.overlay
    width: Math.min(Overlay.overlay ? Overlay.overlay.width * 0.92 : 1100, 1100)
    height: Math.min(Overlay.overlay ? Overlay.overlay.height * 0.9 : 820, 820)

    property string activeTab: "technical"
    property var parameters: []
    property var initialValues: ({})

    readonly property real techParamColRatio: 0.22
    readonly property real techValueColRatio: 0.28
    readonly property real techDescColRatio: 0.50

    background: Rectangle {
        radius: MlDialogTheme.dialogRadius
        color: MlDialogTheme.dialogBg
        border.width: 1
        border.color: MlDialogTheme.borderColor
    }

    function reloadParameters() {
        reloadParametersFromValues({})
    }

    function reloadParametersFromValues(existingValues) {
        parameters = MethodLibraryStore.parameterConfig(methodId, methodNameEn)
        var saved = sequenceMode ? ({}) : MethodLibraryStore.savedParamValues(methodId, methodNameEn)
        var values = {}
        for (var i = 0; i < parameters.length; ++i) {
            var p = parameters[i]
            if (existingValues[p.name] !== undefined)
                values[p.name] = existingValues[p.name]
            else if (saved[p.name] !== undefined)
                values[p.name] = saved[p.name]
            else
                values[p.name] = p.defaultValue
        }
        initialValues = values
        paramValues = values
    }

    function formatValidationDetail(errors) {
        var lines = []
        if (!errors)
            return ""
        for (var i = 0; i < errors.length; ++i) {
            var item = errors[i]
            var name = String(item.paramName || "").trim()
            var msg = String(item.message || "").trim()
            if (name.length > 0 && msg.length > 0)
                lines.push("• " + name + "：" + msg)
            else if (msg.length > 0)
                lines.push("• " + msg)
            else if (name.length > 0)
                lines.push("• " + name)
        }
        return lines.join("\n")
    }

    function saveParameters() {
        var result = sequenceMode
                     ? MethodLibraryStore.validateMethodParameters(methodId, methodNameEn, paramValues)
                     : MethodLibraryStore.saveMethodParameters(methodId, methodNameEn, paramValues)
        if (result.ok) {
            initialValues = JSON.parse(JSON.stringify(paramValues))
            saveRequested(paramValues)
            sequenceMode = false
            root.close()
            return
        }
        var errors = result.errors || []
        var detail = formatValidationDetail(errors)
        validationTipsDialog.showError(
            qsTr("参数校验失败"),
            detail.length > 0 ? qsTr("以下参数不符合规则：") : String(result.message || qsTr("参数校验失败")),
            detail
        )
    }

    function resetValues() {
        paramValues = JSON.parse(JSON.stringify(initialValues))
    }

    function paramFullDescription(param) {
        if (!param)
            return ""
        var parts = []
        var desc = String(param.description || "").trim()
        if (desc.length > 0)
            parts.push(desc)
        var range = String(param.range || "").trim()
        if (range.length > 0)
            parts.push(qsTr("范围：") + range)
        var limit = String(param.validateMessage || "").trim()
        if (limit.length > 0)
            parts.push(qsTr("限制：") + limit)
        return parts.join("；")
    }

    function openForMethod(method, viewOnly) {
        if (!method)
            return
        sequenceMode = false
        readOnly = viewOnly === true
        methodId = String(method.id || "")
        methodName = String(method.name || "")
        var code = String(method.methodCode || "")
        methodNameEn = code.length > 0 ? code : String(method.nameEn || "")
        diagramId = String(method.diagramId || MethodLibraryStore.diagramIdForNameEn(methodNameEn))
        reloadParameters()
        open()
    }

    function openForSequenceStep(method, stepConfig) {
        if (!method)
            return
        sequenceMode = true
        readOnly = false
        methodId = String(method.id || "")
        methodName = String(method.name || "")
        var cfg = stepConfig || {}
        var code = String(cfg.methodNameEn || method.methodCode || method.nameEn || "")
        methodNameEn = code
        diagramId = String(method.diagramId || MethodLibraryStore.diagramIdForNameEn(methodNameEn))
        reloadParametersFromValues(cfg.paramValues || MethodLibraryStore.defaultParamValues(methodId, methodNameEn))
        open()
    }

    onClosed: {
        readOnly = false
        sequenceMode = false
    }

    onOpened: {
        if (methodId.length > 0 || methodNameEn.length > 0)
            reloadParameters()
    }

    onMethodIdChanged: if (opened) reloadParameters()
    onMethodNameEnChanged: if (opened) reloadParameters()

    contentItem: ColumnLayout {
        spacing: 0

        MlDialogHeader {
            title: root.readOnly
                   ? (root.displayMethodName + qsTr(" - 详情"))
                   : root.methodName
            subtitle: root.readOnly ? "" : (root.methodNameEn + qsTr(" - 方法参数设置"))
            onCloseClicked: root.close()
        }

        MlDialogSeparator {}

        MlEditorTabBar {
            activeTab: root.activeTab
            onTabSelected: function(tabId) { root.activeTab = tabId }
        }

        MlDialogSeparator {}

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: width
            contentHeight: tabContent.implicitHeight + 48
            boundsBehavior: Flickable.StopAtBounds

            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            Item {
                id: tabContent
                width: parent.width - 48
                x: 24
                y: 24
                implicitHeight: activeTab === "technical" ? technicalPanel.implicitHeight
                                : (activeTab === "filter" ? filterPanel.implicitHeight : advancedPanel.implicitHeight)

                MlEditorTechnicalPanel {
                    id: technicalPanel
                    visible: root.activeTab === "technical"
                    host: root
                }

                MlEditorFilterPanel {
                    id: filterPanel
                    visible: root.activeTab === "filter"
                    host: root
                }

                MlEditorAdvancedPanel {
                    id: advancedPanel
                    visible: root.activeTab === "advanced"
                    host: root
                }
            }
        }

        MlDialogSeparator {
            visible: !root.readOnly
        }

        MlEditorFooter {
            visible: !root.readOnly
            host: root
        }
    }

    MlTipsDialog {
        id: validationTipsDialog
        dialogWidth: 480
    }
}
