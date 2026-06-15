import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

Popup {
    id: root
    signal saved(var config)

    property var step: null
    property var editConfig: ({})

    signal configReset()

    readonly property color fgColor: "#1D2129"
    readonly property color mutedColor: "#86909C"
    readonly property color borderColor: "#E8E8E8"
    readonly property color sectionBg: "#33F5F5F5"
    readonly property color primaryColor: Theme.inesaPrimaryBlue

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
    y: parent ? Math.round((parent.height - implicitHeight) / 2) : 0

    readonly property int maxBodyHeight: parent ? Math.round(parent.height * 0.9) - 122 : 560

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
        waitConditionCombo.currentIndex = editConfig.waitCondition === "stable" ? 1 : 0
        triggerTypeCombo.currentIndex = editConfig.triggerType === "TO" ? 1 : 0
        ttlLevelCombo.currentIndex = editConfig.ttlLevel === "low" ? 1 : 0
        configReset()
    }

    Overlay.modal: Rectangle { color: "#59000000" }
    background: Rectangle { radius: 8; color: "#FFFFFF"; border.width: 1; border.color: root.borderColor }

    // ── 通用数值输入（标签 + 输入框 + 单位 + 提示） ──
    component NumField: ColumnLayout {
        id: nf
        property string label: ""
        property string hint: ""
        property string unit: ""
        property string configKey: ""
        property real defaultValue: 0
        property real minimumValue: 0
        property real maximumValue: 9999
        property bool isFloat: false

        Layout.fillWidth: true
        spacing: 8

        Label {
            Layout.fillWidth: true
            text: nf.label
            font.pixelSize: 13
            color: root.fgColor
            wrapMode: Text.WordWrap
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            TextField {
                id: nfField
                Layout.fillWidth: true
                font.pixelSize: 14
                color: root.fgColor
                padding: 8
                leftPadding: 16
                rightPadding: 16
                selectByMouse: true
                background: Rectangle {
                    radius: 8
                    border.width: 1
                    border.color: nfField.activeFocus ? root.primaryColor : root.borderColor
                    color: "#FFFFFF"
                }
                function display() {
                    var v = root.num(nf.configKey, nf.defaultValue)
                    nfField.text = nf.isFloat ? String(v) : String(Math.round(v))
                }
                function commit() {
                    var n = nf.isFloat ? parseFloat(text) : parseInt(text, 10)
                    if (isNaN(n))
                        n = nf.defaultValue
                    n = Math.max(nf.minimumValue, Math.min(nf.maximumValue, n))
                    var patch = {}
                    patch[nf.configKey] = n
                    root.patchConfig(patch)
                    text = nf.isFloat ? String(n) : String(Math.round(n))
                }
                onEditingFinished: commit()
                onAccepted: commit()
                Component.onCompleted: display()
                Connections { target: root; function onConfigReset() { nfField.display() } }
            }
            Label {
                visible: nf.unit.length > 0
                text: nf.unit
                font.pixelSize: 13
                color: root.mutedColor
                Layout.preferredWidth: nf.unit.length > 2 ? 40 : 32
            }
        }
        Label {
            visible: nf.hint.length > 0
            Layout.fillWidth: true
            text: nf.hint
            font.pixelSize: 11
            color: root.mutedColor
            wrapMode: Text.WordWrap
        }
    }

    // ── 通用卡片容器（标题 + 内容） ──
    component SectionCard: Rectangle {
        id: card
        property string title: ""
        property bool emphasizeTitle: false
        default property alias content: cardCol.data

        Layout.fillWidth: true
        implicitHeight: cardCol.implicitHeight + 32
        radius: 8
        color: root.sectionBg
        border.width: 1
        border.color: root.borderColor

        ColumnLayout {
            id: cardCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 16
            spacing: 16

            Label {
                visible: card.title.length > 0
                text: card.title
                font.pixelSize: card.emphasizeTitle ? 14 : 12
                font.weight: card.emphasizeTitle ? Font.Medium : Font.Normal
                color: card.emphasizeTitle ? root.fgColor : "#991D2129"
            }
        }
    }

    component HintLabel: Label {
        Layout.fillWidth: true
        font.pixelSize: 12
        color: root.mutedColor
        wrapMode: Text.WordWrap
    }

    // 固定尺寸单选（约为默认 70%，选中/未选中外框不变）
    component CompactRadio: RadioButton {
        id: control
        readonly property real outerSize: 14
        readonly property real innerSize: 8

        Layout.preferredWidth: outerSize
        Layout.preferredHeight: outerSize
        Layout.alignment: Qt.AlignTop
        Layout.topMargin: 2
        spacing: 0
        padding: 0

        indicator: Item {
            implicitWidth: control.outerSize
            implicitHeight: control.outerSize
            x: control.leftPadding + (control.availableWidth - width) / 2
            y: control.topPadding + (control.availableHeight - height) / 2

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: "transparent"
                border.width: 1.5
                border.color: control.checked ? root.primaryColor : root.borderColor
            }
            Rectangle {
                anchors.centerIn: parent
                width: control.innerSize
                height: control.innerSize
                radius: width / 2
                color: root.primaryColor
                visible: control.checked
            }
        }

        contentItem: Item {
            implicitWidth: 0
            implicitHeight: 0
        }
    }

    component CompactCheckBox: CheckBox {
        id: control
        readonly property real boxSize: 14

        Layout.preferredWidth: boxSize
        Layout.preferredHeight: boxSize
        Layout.alignment: Qt.AlignTop
        Layout.topMargin: 2
        spacing: 0
        padding: 0

        indicator: Item {
            implicitWidth: control.boxSize
            implicitHeight: control.boxSize
            x: control.leftPadding + (control.availableWidth - width) / 2
            y: control.topPadding + (control.availableHeight - height) / 2

            Rectangle {
                anchors.fill: parent
                radius: 3
                color: control.checked ? root.primaryColor : "#FFFFFF"
                border.width: 1.5
                border.color: control.checked ? root.primaryColor : root.borderColor
            }
            Label {
                anchors.centerIn: parent
                text: "\u2713"
                font.pixelSize: 10
                font.weight: Font.Bold
                color: "#FFFFFF"
                visible: control.checked
            }
        }

        contentItem: Item {
            implicitWidth: 0
            implicitHeight: 0
        }
    }

    contentItem: ColumnLayout {
        spacing: 0

        // 头部
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 52
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.topMargin: 16
            Layout.bottomMargin: 16

            ColumnLayout {
                anchors.left: parent.left
                anchors.right: closeBtn.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Label {
                    Layout.fillWidth: true
                    text: qsTr("编辑步骤参数")
                    font.pixelSize: 18
                    font.weight: Font.Medium
                    color: root.fgColor
                }
                Label {
                    Layout.fillWidth: true
                    visible: step
                    text: step ? ("Ns" + step.ns + " - " + step.name) : ""
                    font.pixelSize: 14
                    color: root.mutedColor
                    elide: Text.ElideRight
                }
            }

            Rectangle {
                id: closeBtn
                anchors.right: parent.right
                anchors.top: parent.top
                width: 32
                height: 32
                radius: 8
                color: closeMouse.containsMouse ? "#F5F5F5" : "transparent"
                SVG { anchors.centerIn: parent; width: 20; height: 20; iconName: "close"; iconColor: root.mutedColor }
                MouseArea {
                    id: closeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.close()
                }
            }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: root.borderColor }

        // 内容（可滚动）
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

                // ── Wait ──
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 16
                    visible: stepType === "wait"

                    Label { text: qsTr("等待时间（秒）"); font.pixelSize: 14; color: root.fgColor }
                    TextField {
                        id: waitTimeField
                        Layout.fillWidth: true
                        font.pixelSize: 14
                        color: root.fgColor
                        padding: 8
                        leftPadding: 16
                        rightPadding: 16
                        selectByMouse: true
                        inputMethodHints: Qt.ImhDigitsOnly
                        validator: IntValidator { bottom: 0; top: 99999 }
                        background: Rectangle {
                            radius: 8
                            border.width: 1
                            border.color: waitTimeField.activeFocus ? root.primaryColor : root.borderColor
                            color: "#FFFFFF"
                        }
                        function commitWaitTime() {
                            var n = parseInt(text, 10)
                            if (isNaN(n))
                                n = 0
                            n = Math.max(0, Math.min(99999, n))
                            text = String(n)
                            root.patchConfig({ waitTime: n })
                        }
                        onEditingFinished: commitWaitTime()
                        onAccepted: commitWaitTime()
                        Connections {
                            target: root
                            function onConfigReset() {
                                waitTimeField.text = String(root.num("waitTime", 5))
                            }
                        }
                    }

                    Label { text: qsTr("等待条件（可选）"); font.pixelSize: 14; color: root.fgColor }
                    ComboBox {
                        id: waitConditionCombo
                        Layout.fillWidth: true
                        model: [ { t: qsTr("定时等待"), v: "time" }, { t: qsTr("等待前序稳定"), v: "stable" } ]
                        textRole: "t"
                        valueRole: "v"
                        onActivated: root.patchConfig({ waitCondition: currentValue })
                    }
                }

                // ── Loop ──
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 16
                    visible: stepType === "loop"

                    Label { text: qsTr("跳转目标（Ns编号）"); font.pixelSize: 14; color: root.fgColor }
                    TextField {
                        id: loopToField
                        Layout.fillWidth: true
                        font.pixelSize: 14
                        color: root.fgColor
                        padding: 8
                        leftPadding: 16
                        rightPadding: 16
                        selectByMouse: true
                        inputMethodHints: Qt.ImhDigitsOnly
                        validator: IntValidator { bottom: 0; top: root.loopToMax }
                        background: Rectangle {
                            radius: 8
                            border.width: 1
                            border.color: loopToField.activeFocus ? root.primaryColor : root.borderColor
                            color: "#FFFFFF"
                        }
                        function commitLoopTo() {
                            var max = root.loopToMax
                            var n = parseInt(text, 10)
                            if (isNaN(n))
                                n = 0
                            n = Math.max(0, Math.min(max, n))
                            text = String(n)
                            root.patchConfig({ loopTo: n })
                        }
                        onEditingFinished: commitLoopTo()
                        onAccepted: commitLoopTo()
                        Connections {
                            target: root
                            function onConfigReset() {
                                loopToField.text = String(root.num("loopTo", 0))
                            }
                        }
                    }
                    HintLabel {
                        text: step ? qsTr("Loop只能向前跳转，范围：Ns0 - Ns%1").arg(Math.max(0, step.ns - 1)) : ""
                    }

                    NumField {
                        label: qsTr("额外重复次数（nc）")
                        configKey: "nc"
                        defaultValue: 0
                        minimumValue: 0
                        maximumValue: 999999
                    }
                    HintLabel { text: qsTr("总轮次 = 1 + nc（首次执行 + 额外重复）") }

                    // 运行前提示
                    SectionCard {
                        title: qsTr("运行前提示")
                        emphasizeTitle: true

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            CompactRadio {
                                checked: root.num("loopPrompt", "auto") === "manual"
                                onClicked: root.patchConfig({ loopPrompt: "manual" })
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Label { text: qsTr("手动模式"); font.pixelSize: 14; color: root.fgColor }
                                HintLabel { text: qsTr("除第一轮首次启动外，每一轮循环开始前弹出确认弹窗，必须点击确定才会启动下一轮") }
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            CompactRadio {
                                checked: root.num("loopPrompt", "auto") === "auto"
                                onClicked: root.patchConfig({ loopPrompt: "auto" })
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Label { text: qsTr("无提示"); font.pixelSize: 14; color: root.fgColor }
                                HintLabel { text: qsTr("全自动不间断循环，无人为弹窗等待，到间隔时间自动开启下一轮") }
                            }
                        }
                        NumField {
                            visible: root.num("loopPrompt", "auto") === "auto"
                            label: qsTr("运行间隔时间 (s)")
                            hint: qsTr("一轮循环结束到下一轮开始之间的静置等待时长；填 0 代表两轮之间无停顿、立刻连续运行")
                            unit: "s"
                            configKey: "loopInterval"
                            defaultValue: 0
                            minimumValue: 0
                            maximumValue: 9999
                        }
                    }

                    // 文件名
                    Label { text: qsTr("文件名"); font.pixelSize: 14; color: root.fgColor }
                    TextField {
                        id: loopFileNameField
                        Layout.fillWidth: true
                        font.pixelSize: 14
                        color: root.fgColor
                        padding: 8
                        leftPadding: 16
                        rightPadding: 16
                        selectByMouse: true
                        placeholderText: Qt.formatDateTime(new Date(), "yyyyMMddHHmmss")
                        background: Rectangle {
                            radius: 8
                            border.width: 1
                            border.color: loopFileNameField.activeFocus ? root.primaryColor : root.borderColor
                            color: "#FFFFFF"
                        }
                        onTextEdited: root.patchConfig({ loopFileName: text })
                        Connections {
                            target: root
                            function onConfigReset() { loopFileNameField.text = root.num("loopFileName", "") }
                        }
                    }
                    HintLabel { text: qsTr("自定义基础名称，留空则自动生成时间戳（如 20260617133535）") }
                    HintLabel { text: qsTr("每轮数据文件自动拼接序号：文件名-1、文件名-2……") }

                    // 储存路径
                    Label { text: qsTr("储存路径"); font.pixelSize: 14; color: root.fgColor }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        TextField {
                            id: loopSavePathField
                            Layout.fillWidth: true
                            font.pixelSize: 14
                            color: root.fgColor
                            padding: 8
                            leftPadding: 16
                            rightPadding: 16
                            selectByMouse: true
                            placeholderText: "D:/测试数据"
                            background: Rectangle {
                                radius: 8
                                border.width: 1
                                border.color: loopSavePathField.activeFocus ? root.primaryColor : root.borderColor
                                color: "#FFFFFF"
                            }
                            onTextEdited: root.patchConfig({ loopSavePath: text })
                            Connections {
                                target: root
                                function onConfigReset() { loopSavePathField.text = root.num("loopSavePath", "") }
                            }
                        }
                        Rectangle {
                            Layout.preferredWidth: browseRow.implicitWidth + 32
                            Layout.preferredHeight: 38
                            radius: 8
                            color: browseMouse.containsMouse ? "#EDEDED" : "#F5F5F5"
                            border.width: 1
                            border.color: root.borderColor
                            Label { id: browseRow; anchors.centerIn: parent; text: qsTr("浏览"); font.pixelSize: 13; color: root.fgColor }
                            MouseArea { id: browseMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor }
                        }
                    }
                    HintLabel { text: qsTr("所有循环生成的数据文件统一保存到该目录") }
                }

                // ── Pause ──
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 16
                    visible: stepType === "pause"

                    SVG {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 12
                        width: 48; height: 48
                        iconName: "pause"; iconColor: root.mutedColor; strokeWidth: 1.75; opacity: 0.3
                    }
                    Label {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: qsTr("Pause模块运行时暂停，等待手动恢复")
                        font.pixelSize: 14
                        color: root.mutedColor
                    }
                    Label {
                        Layout.fillWidth: true
                        Layout.bottomMargin: 12
                        horizontalAlignment: Text.AlignHCenter
                        text: qsTr("无需配置参数")
                        font.pixelSize: 12
                        color: root.mutedColor
                    }
                }

                // ── TI/TO ──
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 16
                    visible: stepType === "ti-to"

                    Label { text: qsTr("触发类型"); font.pixelSize: 14; color: root.fgColor }
                    ComboBox {
                        id: triggerTypeCombo
                        Layout.fillWidth: true
                        model: [ { t: qsTr("TI 输入触发"), v: "TI" }, { t: qsTr("TO 输出触发"), v: "TO" } ]
                        textRole: "t"
                        valueRole: "v"
                        onActivated: root.patchConfig({ triggerType: currentValue })
                    }
                    Label { text: qsTr("TTL电平"); font.pixelSize: 14; color: root.fgColor }
                    ComboBox {
                        id: ttlLevelCombo
                        Layout.fillWidth: true
                        model: [ { t: qsTr("高电平"), v: "high" }, { t: qsTr("低电平"), v: "low" } ]
                        textRole: "t"
                        valueRole: "v"
                        onActivated: root.patchConfig({ ttlLevel: currentValue })
                    }
                }

                // ── Step 阶跃函数 ──
                ColumnLayout {
                    id: stepColumn
                    Layout.fillWidth: true
                    spacing: 16
                    visible: stepType === "step"

                    readonly property bool isGalvano: root.num("galvanoMode", false) === true

                    HintLabel {
                        text: qsTr("阶跃函数，用于生成连续方波信号，适用于电极调节、清洁或其他用途。执行时不会采集或显示数据。")
                        font.pixelSize: 13
                    }

                    // 模式切换
                    SectionCard {
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            CompactCheckBox {
                                checked: root.num("galvanoMode", false) === true
                                onToggled: root.patchConfig({ galvanoMode: checked })
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Label { text: qsTr("恒电流模式"); font.pixelSize: 14; font.weight: Font.Medium; color: root.fgColor }
                                HintLabel { text: qsTr("勾选后切换为恒流阶跃（E → I）；取消勾选为恒电位阶跃") }
                            }
                        }
                    }

                    // 起始条件
                    SectionCard {
                        title: qsTr("起始条件")
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 16
                            NumField {
                                Layout.fillWidth: true
                                Layout.preferredWidth: 0
                                label: qsTr("起始电位 (V)"); hint: qsTr("-10 ~ +10 V，阶跃前稳定输出值")
                                unit: "V"; configKey: "initE"; defaultValue: 0; minimumValue: -10; maximumValue: 10; isFloat: true
                            }
                            NumField {
                                Layout.fillWidth: true
                                Layout.preferredWidth: 0
                                label: qsTr("持续时间 (s)"); hint: qsTr("0 ~ 100000 s，静置后进入阶跃循环")
                                unit: "s"; configKey: "initT"; defaultValue: 2; minimumValue: 0; maximumValue: 100000; isFloat: true
                            }
                        }
                    }

                    // 阶跃段 1
                    SectionCard {
                        title: qsTr("阶跃段 1")
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 16
                            NumField {
                                Layout.fillWidth: true
                                Layout.preferredWidth: 0
                                label: stepColumn.isGalvano ? qsTr("阶跃电流 I1 (A)") : qsTr("阶跃电位 E1 (V)")
                                hint: qsTr("-10 ~ +10，第一段阶跃输出值")
                                unit: stepColumn.isGalvano ? "A" : "V"
                                configKey: "step1Val"; defaultValue: 0.5; minimumValue: -10; maximumValue: 10; isFloat: true
                            }
                            NumField {
                                Layout.fillWidth: true
                                Layout.preferredWidth: 0
                                label: qsTr("阶跃时间 1 (s)"); hint: qsTr("0.0001 ~ 100000 s")
                                unit: "s"; configKey: "step1T"; defaultValue: 1; minimumValue: 0.0001; maximumValue: 100000; isFloat: true
                            }
                        }
                    }

                    // 阶跃段 2
                    SectionCard {
                        title: qsTr("阶跃段 2")
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 16
                            NumField {
                                Layout.fillWidth: true
                                Layout.preferredWidth: 0
                                label: stepColumn.isGalvano ? qsTr("阶跃电流 I2 (A)") : qsTr("阶跃电位 E2 (V)")
                                hint: qsTr("-10 ~ +10，第二段阶跃输出值")
                                unit: stepColumn.isGalvano ? "A" : "V"
                                configKey: "step2Val"; defaultValue: -0.5; minimumValue: -10; maximumValue: 10; isFloat: true
                            }
                            NumField {
                                Layout.fillWidth: true
                                Layout.preferredWidth: 0
                                label: qsTr("阶跃时间 2 (s)"); hint: qsTr("0.0001 ~ 100000 s")
                                unit: "s"; configKey: "step2T"; defaultValue: 1; minimumValue: 0.0001; maximumValue: 100000; isFloat: true
                            }
                        }
                    }

                    // 阶跃段数
                    SectionCard {
                        NumField {
                            label: qsTr("阶跃段数"); hint: qsTr("1 ~ 2,000,000,000，E1/I1→E2/I2 为一组完整阶跃段")
                            unit: "组"; configKey: "stepCount"; defaultValue: 10; minimumValue: 1; maximumValue: 2000000000
                        }
                    }

                    // 运行逻辑说明
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: logicCol.implicitHeight + 24
                        radius: 8
                        color: "#0D206DB1"
                        border.width: 1
                        border.color: "#33206DB1"
                        ColumnLayout {
                            id: logicCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 12
                            spacing: 2
                            Label { text: qsTr("运行逻辑"); font.pixelSize: 12; font.weight: Font.Medium; color: root.primaryColor }
                            Label { text: qsTr("① 稳定在起始电位，持续【持续时间】"); font.pixelSize: 12; color: root.mutedColor }
                            Label { text: qsTr("② 循环 N 组阶跃（N = 阶跃段数）"); font.pixelSize: 12; color: root.mutedColor }
                            Label { Layout.leftMargin: 12; text: stepColumn.isGalvano ? qsTr("→ 输出 I1，保持阶跃时间 1") : qsTr("→ 输出 E1，保持阶跃时间 1"); font.pixelSize: 12; color: root.mutedColor }
                            Label { Layout.leftMargin: 12; text: stepColumn.isGalvano ? qsTr("→ 切换 I2，保持阶跃时间 2") : qsTr("→ 切换 E2，保持阶跃时间 2"); font.pixelSize: 12; color: root.mutedColor }
                            Label { text: qsTr("③ 全部段数结束，自动执行下一序列步骤"); font.pixelSize: 12; color: root.mutedColor }
                        }
                    }
                }

                // ── 特殊方法参数（预处理 / 活化 / 外设） ──
                EsEditStepSpecialMethodPanel {
                    visible: stepType === "method" && root.isSpecialMethod
                    methodId: root.methodId
                    editConfig: root.editConfig
                    onPatchConfig: function(patch) { root.patchConfig(patch) }
                }

                // ── Method（通用占位） ──
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    visible: stepType === "method" && !root.isSpecialMethod

                    SVG {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 12
                        width: 48; height: 48
                        iconName: "flaskConical"; iconColor: root.primaryColor; opacity: 0.5
                    }
                    Label {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: step ? step.name : ""
                        font.pixelSize: 14
                        font.weight: Font.Medium
                        color: root.fgColor
                    }
                    Label {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: qsTr("方法参数需要在方法编辑器中配置")
                        font.pixelSize: 13
                        color: root.mutedColor
                    }
                    Label {
                        Layout.fillWidth: true
                        Layout.bottomMargin: 12
                        horizontalAlignment: Text.AlignHCenter
                        text: qsTr("可在\"方法库\"模块中编辑此方法的详细参数")
                        font.pixelSize: 12
                        color: root.mutedColor
                    }
                }
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: root.borderColor }

        // 底部按钮
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 24
            spacing: 12
            Item { Layout.fillWidth: true }
            Rectangle {
                Layout.preferredWidth: 96
                Layout.preferredHeight: 36
                radius: 8
                color: cancelMouse.containsMouse ? "#F5F5F5" : "#FFFFFF"
                border.width: 1
                border.color: root.borderColor
                Label { anchors.centerIn: parent; text: qsTr("取消"); font.pixelSize: 14; color: root.fgColor }
                MouseArea { id: cancelMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.close() }
            }
            Rectangle {
                visible: root.canSave
                Layout.preferredWidth: 96
                Layout.preferredHeight: 36
                radius: 8
                color: saveMouse.containsMouse ? "#1A5A93" : root.primaryColor
                Label { anchors.centerIn: parent; text: qsTr("保存"); font.pixelSize: 14; color: "#FFFFFF" }
                MouseArea {
                    id: saveMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.stepType === "wait")
                            waitTimeField.commitWaitTime()
                        if (root.stepType === "loop")
                            loopToField.commitLoopTo()
                        root.saved(editConfig)
                        root.close()
                    }
                }
            }
        }
    }
}
