import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.ExperimentsSeq 1.0

Popup {
    id: root
    signal saved(var config)

    property var step: null
    property var editConfig: ({})

    signal configReset()

    readonly property color fgColor: EsDialogTheme.fgColor
    readonly property color mutedColor: EsDialogTheme.mutedColor
    readonly property color borderColor: EsDialogTheme.borderColor
    readonly property color sectionBg: EsDialogTheme.sectionBg
    readonly property color primaryColor: EsDialogTheme.primaryColor

    readonly property string stepType: step ? String(step.type || "") : ""
    readonly property string methodId: step ? String(step.methodId || "") : ""
    readonly property bool isSpecialMethod: ["PRE-001", "PRE-002", "ELE-001", "PER-001"].indexOf(methodId) >= 0
    readonly property bool canSave: stepType === "wait" || stepType === "loop"
                                    || stepType === "ti-to" || stepType === "step"
                                    || (stepType === "method" && isSpecialMethod)
    readonly property int loopToMax: step ? Math.max(0, step.ns - 1) : 0

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 0
    width: Math.min(672, (parent ? parent.width : 672) - 40)
    x: parent ? Math.round((parent.width - width) / 2) : 0

    readonly property int maxDialogHeight: parent ? Math.round(parent.height * 2 / 3) : 560
    readonly property int chromeHeight: 154
    readonly property int maxBodyHeight: Math.max(100, maxDialogHeight - chromeHeight)

    height: Math.min(contentItem.implicitHeight, maxDialogHeight)
    y: parent ? Math.round((parent.height - height) / 2) : 0

    function num(key, def) {
        var v = editConfig[key]
        return v !== undefined ? v : def
    }

    function patchConfig(patch) {
        editConfig = Object.assign({}, editConfig, patch)
    }

    function specialMethodDefaults(methodId, cfg) {
        if (methodId === "PRE-001") {
            return Object.assign({}, cfg, {
                stabilityThreshold: cfg.stabilityThreshold !== undefined ? cfg.stabilityThreshold : 1,
                stabilityDuration: cfg.stabilityDuration !== undefined ? cfg.stabilityDuration : 30,
                maxDuration: cfg.maxDuration !== undefined ? cfg.maxDuration : 1800,
                filterPotential: cfg.filterPotential || "自动",
                filterCurrent: cfg.filterCurrent || "自动",
                filterSignal: cfg.filterSignal || "自动"
            })
        }
        if (methodId === "PRE-002") {
            return Object.assign({}, cfg, {
                testE: cfg.testE !== undefined ? cfg.testE : 0,
                testEAuto: !!cfg.testEAuto,
                stepAmp: cfg.stepAmp !== undefined ? cfg.stepAmp : 0.05,
                compensationPct: cfg.compensationPct !== undefined ? cfg.compensationPct : 85,
                overshoot: cfg.overshoot !== undefined ? cfg.overshoot : 2,
                scope: cfg.scope || "once",
                calcMode: cfg.calcMode || "auto",
                manualRs: cfg.manualRs !== undefined ? cfg.manualRs : 10,
                rsMin: cfg.rsMin !== undefined ? cfg.rsMin : 0.5,
                rsMax: cfg.rsMax !== undefined ? cfg.rsMax : 50,
                oscillationCheck: cfg.oscillationCheck !== false,
                failAction: cfg.failAction || "abort"
            })
        }
        if (methodId === "ELE-001") {
            return Object.assign({}, cfg, {
                step1V: cfg.step1V !== undefined ? cfg.step1V : 5,
                step1T: cfg.step1T !== undefined ? cfg.step1T : 5,
                step2V: cfg.step2V !== undefined ? cfg.step2V : 8,
                step2T: cfg.step2T !== undefined ? cfg.step2T : 8,
                step3V: cfg.step3V !== undefined ? cfg.step3V : 10,
                step3T: cfg.step3T !== undefined ? cfg.step3T : 10,
                stirring: cfg.stirring !== false
            })
        }
        if (methodId === "PER-001") {
            return Object.assign({}, cfg, {
                rpm: cfg.rpm !== undefined ? cfg.rpm : 1000,
                rotDeposition: cfg.rotDeposition !== false,
                rotRest: cfg.rotRest !== false,
                rotRun: cfg.rotRun !== false,
                rotInterval: cfg.rotInterval !== false
            })
        }
        return cfg
    }

    onOpened: {
        if (!step)
            return
        var cfg = step.config || {}
        editConfig = Object.assign({}, cfg, {
            waitTime: cfg.waitTime !== undefined ? cfg.waitTime : 5,
            waitCondition: cfg.waitCondition || "time",
            loopTo: cfg.loopTo !== undefined ? cfg.loopTo : 0,
            nc: cfg.nc !== undefined ? cfg.nc : 0,
            loopPrompt: cfg.loopPrompt || "auto",
            loopInterval: cfg.loopInterval !== undefined ? cfg.loopInterval : 0,
            loopFileName: cfg.loopFileName || "",
            loopSavePath: cfg.loopSavePath || "",
            triggerType: cfg.triggerType || "TI",
            ttlLevel: cfg.ttlLevel || "high",
            galvanoMode: !!cfg.galvanoMode,
            initE: cfg.initE !== undefined ? cfg.initE : 0,
            initT: cfg.initT !== undefined ? cfg.initT : 2,
            step1Val: cfg.step1Val !== undefined ? cfg.step1Val : 0.5,
            step1T: cfg.step1T !== undefined ? cfg.step1T : 1,
            step2Val: cfg.step2Val !== undefined ? cfg.step2Val : -0.5,
            step2T: cfg.step2T !== undefined ? cfg.step2T : 1,
            stepCount: cfg.stepCount !== undefined ? cfg.stepCount : 10
        })
        if (isSpecialMethod)
            editConfig = specialMethodDefaults(methodId, editConfig)
        configReset()
    }

    Overlay.modal: Rectangle { color: EsDialogTheme.overlayDim }
    background: Rectangle {
        radius: EsDialogTheme.dialogRadius
        color: EsDialogTheme.dialogBg
        border.width: 1
        border.color: EsDialogTheme.borderColor
    }

    contentItem: ColumnLayout {
        spacing: 0

        EsDialogHeader {
            title: qsTr("编辑步骤参数")
            subtitle: step ? ("Ns" + step.ns + " - " + step.name) : ""
            onCloseClicked: root.close()
        }

        EsDialogSeparator {}

        Flickable {
            id: flick
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(bodyCol.implicitHeight + 48, root.maxBodyHeight)
            clip: true
            contentWidth: width
            contentHeight: bodyCol.implicitHeight + 48
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}

            ColumnLayout {
                id: bodyCol
                x: 24
                y: 24
                width: flick.width - 48
                spacing: 16

                EsEditWaitPanel {
                    id: waitPanel
                    visible: root.stepType === "wait"
                    host: root
                    step: root.step
                }
                EsEditLoopPanel {
                    id: loopPanel
                    visible: root.stepType === "loop"
                    host: root
                    step: root.step
                }
                EsEditPausePanel {
                    visible: root.stepType === "pause"
                    host: root
                }
                EsEditTiToPanel {
                    visible: root.stepType === "ti-to"
                    host: root
                }
                EsEditStepFunctionPanel {
                    visible: root.stepType === "step"
                    host: root
                }
                EsEditStepSpecialMethodPanel {
                    visible: root.stepType === "method" && root.isSpecialMethod
                    host: root
                }
                EsEditMethodPlaceholderPanel {
                    visible: root.stepType === "method" && !root.isSpecialMethod
                    host: root
                    step: root.step
                }
            }
        }

        EsDialogSeparator {}

        EsDialogFooter {
            primaryText: qsTr("保存")
            primaryVisible: root.canSave
            onCancelClicked: root.close()
            onPrimaryClicked: {
                if (root.stepType === "wait")
                    waitPanel.commit()
                if (root.stepType === "loop")
                    loopPanel.commit()
                root.saved(editConfig)
                root.close()
            }
        }
    }
}
