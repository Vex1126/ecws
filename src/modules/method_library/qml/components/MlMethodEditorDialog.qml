import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.MethodLibrary 1.0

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

    background: Rectangle {
        radius: 8
        color: "#FFFFFF"
        border.width: 1
        border.color: "#E8E8E8"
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

    readonly property real techParamColRatio: 0.22
    readonly property real techValueColRatio: 0.28
    readonly property real techDescColRatio: 0.50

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

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 72

            ColumnLayout {
                anchors.left: parent.left
                anchors.leftMargin: 24
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: closeButton.left
                anchors.rightMargin: 12
                spacing: 4

                Label {
                    Layout.fillWidth: true
                    text: root.readOnly
                          ? (root.displayMethodName + qsTr(" - 详情"))
                          : root.methodName
                    font.pixelSize: 18
                    font.weight: Font.Medium
                    color: "#1D2129"
                    elide: Text.ElideRight
                }

                Label {
                    Layout.fillWidth: true
                    visible: !root.readOnly
                    text: root.methodNameEn + qsTr(" - 方法参数设置")
                    font.pixelSize: 14
                    color: "#86909C"
                    elide: Text.ElideRight
                }
            }

            Rectangle {
                id: closeButton
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.top: parent.top
                anchors.topMargin: 16
                width: 32
                height: 32
                radius: 8
                color: closeMouse.containsMouse ? "#F5F5F5" : "transparent"

                SVG {
                    anchors.centerIn: parent
                    width: 20
                    height: 20
                    iconName: "close"
                    iconColor: "#86909C"
                    strokeWidth: 1.5
                }

                MouseArea {
                    id: closeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.close()
                }
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: "#E8E8E8" }

        Row {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            spacing: 16

            Repeater {
                model: [
                    { id: "technical", label: qsTr("技术参数"), icon: "settings" },
                    { id: "filter", label: qsTr("滤波器"), icon: "slidersH" },
                    { id: "advanced", label: qsTr("高级"), icon: "slidersH" }
                ]

                delegate: Item {
                    required property var modelData
                    width: tabRow.implicitWidth + 32
                    height: 48

                    Row {
                        id: tabRow
                        anchors.centerIn: parent
                        spacing: 8

                        SVG {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 16
                            height: 16
                            iconName: modelData.icon
                            iconColor: root.activeTab === modelData.id ? Theme.inesaPrimaryBlue : "#86909C"
                            strokeWidth: 1.5
                        }

                        Label {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            font.pixelSize: 14
                            font.weight: Font.Medium
                            color: root.activeTab === modelData.id ? Theme.inesaPrimaryBlue : "#86909C"
                        }
                    }

                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 2
                        color: Theme.inesaPrimaryBlue
                        visible: root.activeTab === modelData.id
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.activeTab = modelData.id
                    }
                }
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: "#E8E8E8" }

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

                RowLayout {
                    id: technicalPanel
                    width: parent.width
                    visible: root.activeTab === "technical"
                    spacing: 16

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.preferredWidth: Math.floor(technicalPanel.width * 0.38)
                        Layout.alignment: Qt.AlignTop
                        spacing: 16

                    Rectangle {
                        id: techParamCard
                        Layout.fillWidth: true
                        radius: 8
                        color: "#FFFFFF"
                        border.width: 1
                        border.color: "#E8E8E8"
                        clip: true
                        implicitHeight: techTable.implicitHeight

                        Column {
                            id: techTable
                            width: parent.width

                            Rectangle {
                                width: parent.width
                                height: 34
                                color: "#80F5F5F5"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 16
                                    anchors.rightMargin: 16
                                    spacing: 8

                                    Label {
                                        Layout.preferredWidth: (parent.width - 16) * root.techParamColRatio
                                        text: qsTr("参数")
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        color: "#1D2129"
                                    }
                                    Label {
                                        Layout.preferredWidth: (parent.width - 16) * root.techValueColRatio
                                        text: qsTr("值")
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        color: "#1D2129"
                                    }
                                    Label {
                                        Layout.preferredWidth: (parent.width - 16) * root.techDescColRatio
                                        text: qsTr("说明")
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        color: "#1D2129"
                                    }
                                }

                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    width: parent.width
                                    height: 1
                                    color: "#E8E8E8"
                                }
                            }

                            Repeater {
                                model: root.parameters

                                delegate: Rectangle {
                                    required property var modelData
                                    required property int index
                                    width: parent.width
                                    height: 32
                                    readonly property bool zebraStripe: index % 2 === 1
                                    readonly property string fullDescription: root.paramFullDescription(modelData)
                                    color: paramRowHover.hovered
                                           ? "#14206DB1"
                                           : (zebraStripe ? "#33F5F5F5" : "transparent")

                                    HoverHandler {
                                        id: paramRowHover
                                    }

                                    ToolTip {
                                        visible: paramRowHover.hovered && fullDescription.length > 0
                                        text: fullDescription
                                        delay: 350
                                    }

                                    RowLayout {
                                        id: paramRow
                                        anchors.fill: parent
                                        anchors.leftMargin: 16
                                        anchors.rightMargin: 16
                                        spacing: 8

                                        Label {
                                            Layout.preferredWidth: (paramRow.width - 16) * root.techParamColRatio
                                            text: String(modelData.name || "")
                                            font.pixelSize: 12
                                            color: "#1D2129"
                                            elide: Text.ElideRight
                                        }

                                        Item {
                                            Layout.preferredWidth: (paramRow.width - 16) * root.techValueColRatio
                                            Layout.preferredHeight: 26

                                            TextField {
                                                visible: modelData.type === "number"
                                                anchors.fill: parent
                                                readOnly: root.readOnly
                                                text: String(root.paramValues[modelData.name] ?? "")
                                                font.pixelSize: 12
                                                padding: 4
                                                verticalAlignment: TextInput.AlignVCenter
                                                color: root.readOnly ? "#86909C" : "#1D2129"
                                                background: Rectangle {
                                                    radius: 4
                                                    border.width: 1
                                                    border.color: "#E8E8E8"
                                                    color: root.readOnly ? "#F7F8FA" : "#FFFFFF"
                                                }
                                                onTextChanged: {
                                                    if (root.readOnly)
                                                        return
                                                    var v = parseFloat(text)
                                                    root.paramValues[modelData.name] = isNaN(v) ? text : v
                                                }
                                            }

                                            ComboBox {
                                                visible: modelData.type === "select"
                                                anchors.fill: parent
                                                enabled: !root.readOnly
                                                model: modelData.options || []
                                                font.pixelSize: 12
                                                Component.onCompleted: {
                                                    var val = root.paramValues[modelData.name]
                                                    currentIndex = Math.max(0, (modelData.options || []).indexOf(val))
                                                }
                                                onActivated: {
                                                    if (!root.readOnly)
                                                        root.paramValues[modelData.name] = currentText
                                                }
                                            }

                                            Rectangle {
                                                visible: modelData.type === "checkbox"
                                                anchors.fill: parent
                                                radius: 4
                                                color: root.readOnly ? "#F7F8FA" : "#FFFFFF"

                                                CheckBox {
                                                    anchors.left: parent.left
                                                    anchors.leftMargin: 8
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    enabled: !root.readOnly
                                                    padding: 0
                                                    leftPadding: 0
                                                    rightPadding: 0
                                                    topPadding: 0
                                                    bottomPadding: 0
                                                    scale: 0.82
                                                    transformOrigin: Item.Left
                                                    checked: !!root.paramValues[modelData.name]
                                                    onToggled: {
                                                        if (!root.readOnly)
                                                            root.paramValues[modelData.name] = checked
                                                    }
                                                }
                                            }
                                        }

                                        Label {
                                            Layout.preferredWidth: (paramRow.width - 16) * root.techDescColRatio
                                            text: fullDescription
                                            font.pixelSize: 11
                                            color: "#86909C"
                                            elide: Text.ElideRight
                                        }
                                    }

                                    Rectangle {
                                        visible: index < root.parameters.length - 1
                                        anchors.bottom: parent.bottom
                                        width: parent.width
                                        height: 1
                                        color: "#E8E8E8"
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        radius: 8
                        color: "#1A59B7BE"
                        border.width: 1
                        border.color: "#4D59B7BE"
                        implicitHeight: tipCol.implicitHeight + 32

                        Column {
                            id: tipCol
                            anchors.fill: parent
                            anchors.margins: 16
                            spacing: 4

                            Label { text: qsTr("参数设置说明"); font.pixelSize: 13; font.weight: Font.Medium; color: "#59B7BE" }
                            Label { text: "• " + qsTr("请根据实验需求设置合适的参数值"); font.pixelSize: 12; color: "#86909C" }
                            Label { text: "• " + qsTr("参数值必须在指定范围内"); font.pixelSize: 12; color: "#86909C" }
                            Label { text: "• " + qsTr("修改后点击\"保存参数\"使设置生效"); font.pixelSize: 12; color: "#86909C" }
                            Label { text: "• " + qsTr("点击\"重置\"恢复默认参数值"); font.pixelSize: 12; color: "#86909C" }
                        }
                    }
                    }

                    MlMethodDiagram {
                        Layout.fillWidth: true
                        Layout.preferredWidth: Math.floor(technicalPanel.width * 0.58)
                        Layout.minimumWidth: 320
                        Layout.alignment: Qt.AlignTop | Qt.AlignHCenter
                        Layout.preferredHeight: Math.max(320, techTable.implicitHeight + tipCol.implicitHeight + 48)
                        diagramId: root.diagramId
                    }
                }

                Column {
                    id: filterPanel
                    width: parent.width
                    visible: root.activeTab === "filter"
                    spacing: 16

                    Rectangle {
                        width: parent.width
                        radius: 8
                        color: "#FFFFFF"
                        border.width: 1
                        border.color: "#E8E8E8"
                        implicitHeight: filterBody.implicitHeight + 48

                        ColumnLayout {
                            id: filterBody
                            anchors.fill: parent
                            anchors.margins: 24
                            spacing: 16

                            Row {
                                spacing: 8
                                SVG { width: 20; height: 20; iconName: "slidersH"; iconColor: Theme.inesaPrimaryBlue; strokeWidth: 1.5 }
                                Label { text: qsTr("滤波器设置"); font.pixelSize: 16; font.weight: Font.Medium; color: "#1D2129" }
                            }

                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: 16
                                rowSpacing: 16

                                ColumnLayout { Layout.fillWidth: true; Label { text: qsTr("模拟滤波器"); font.pixelSize: 14; color: "#1D2129" }
                                    ComboBox { Layout.fillWidth: true; model: [qsTr("不使用"), qsTr("低通滤波器"), qsTr("高通滤波器"), qsTr("带通滤波器")] } }
                                ColumnLayout { Layout.fillWidth: true; Label { text: qsTr("截止频率 (Hz)"); font.pixelSize: 14; color: "#1D2129" }
                                    TextField { Layout.fillWidth: true; placeholderText: "1000"; font.pixelSize: 14; padding: 8; background: Rectangle { radius: 4; border.width: 1; border.color: "#E8E8E8" } } }
                                ColumnLayout { Layout.fillWidth: true; Label { text: qsTr("数字滤波器"); font.pixelSize: 14; color: "#1D2129" }
                                    ComboBox { Layout.fillWidth: true; model: [qsTr("不使用"), qsTr("移动平均"), qsTr("中值滤波"), "Savitzky-Golay"] } }
                                ColumnLayout { Layout.fillWidth: true; Label { text: qsTr("滤波窗口"); font.pixelSize: 14; color: "#1D2129" }
                                    TextField { Layout.fillWidth: true; placeholderText: "5"; font.pixelSize: 14; padding: 8; background: Rectangle { radius: 4; border.width: 1; border.color: "#E8E8E8" } } }
                            }

                            Row {
                                spacing: 8
                                CheckBox { }
                                Label { text: qsTr("启用自适应滤波"); font.pixelSize: 14; color: "#1D2129" }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                radius: 8
                                color: "#1A59B7BE"
                                border.width: 1
                                border.color: "#4D59B7BE"
                                implicitHeight: filterTip.implicitHeight + 32

                                Column {
                                    id: filterTip
                                    anchors.fill: parent
                                    anchors.margins: 16
                                    spacing: 4
                                    Label { text: qsTr("滤波器说明"); font.pixelSize: 13; font.weight: Font.Medium; color: "#59B7BE" }
                                    Label { text: "• " + qsTr("滤波器可以有效降低测量噪声"); font.pixelSize: 12; color: "#86909C" }
                                    Label { text: "• " + qsTr("截止频率应根据信号特性选择"); font.pixelSize: 12; color: "#86909C" }
                                    Label { text: "• " + qsTr("过度滤波可能导致信号失真"); font.pixelSize: 12; color: "#86909C" }
                                }
                            }
                        }
                    }
                }

                Column {
                    id: advancedPanel
                    width: parent.width
                    visible: root.activeTab === "advanced"
                    spacing: 16

                    Rectangle {
                        width: parent.width
                        radius: 8
                        color: "#FFFFFF"
                        border.width: 1
                        border.color: "#E8E8E8"
                        implicitHeight: advBody.implicitHeight + 48

                        ColumnLayout {
                            id: advBody
                            anchors.fill: parent
                            anchors.margins: 24
                            spacing: 16

                            Row {
                                spacing: 8
                                SVG { width: 20; height: 20; iconName: "slidersH"; iconColor: Theme.inesaPrimaryBlue; strokeWidth: 1.5 }
                                Label { text: qsTr("高级设置"); font.pixelSize: 16; font.weight: Font.Medium; color: "#1D2129" }
                            }

                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: 16
                                rowSpacing: 16

                                ColumnLayout { Layout.fillWidth: true; Label { text: qsTr("iR补偿方式"); font.pixelSize: 14; color: "#1D2129" }
                                    ComboBox { Layout.fillWidth: true; model: [qsTr("不补偿"), qsTr("正反馈补偿"), qsTr("电流中断法"), qsTr("EIS测定补偿")] } }
                                ColumnLayout { Layout.fillWidth: true; Label { text: qsTr("补偿比例 (%)"); font.pixelSize: 14; color: "#1D2129" }
                                    TextField { Layout.fillWidth: true; placeholderText: "85"; font.pixelSize: 14; padding: 8; background: Rectangle { radius: 4; border.width: 1; border.color: "#E8E8E8" } } }
                                ColumnLayout { Layout.fillWidth: true; Label { text: qsTr("数据存储格式"); font.pixelSize: 14; color: "#1D2129" }
                                    ComboBox { Layout.fillWidth: true; model: [qsTr("二进制格式(.bin)"), qsTr("文本格式(.txt)"), qsTr("CSV格式(.csv)"), qsTr("Excel格式(.xlsx)")] } }
                                ColumnLayout { Layout.fillWidth: true; Label { text: qsTr("数据压缩"); font.pixelSize: 14; color: "#1D2129" }
                                    ComboBox { Layout.fillWidth: true; model: [qsTr("不压缩"), "ZIP" + qsTr("压缩"), "GZIP" + qsTr("压缩")] } }
                            }

                            Column {
                                spacing: 8

                                Row {
                                    spacing: 8
                                    CheckBox { checked: true }
                                    Label {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: qsTr("自动保存实验数据")
                                        font.pixelSize: 14
                                        color: "#1D2129"
                                    }
                                }

                                Row {
                                    spacing: 8
                                    CheckBox { }
                                    Label {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: qsTr("记录环境参数（温度、湿度等）")
                                        font.pixelSize: 14
                                        color: "#1D2129"
                                    }
                                }

                                Row {
                                    spacing: 8
                                    CheckBox { checked: true }
                                    Label {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: qsTr("生成实验报告")
                                        font.pixelSize: 14
                                        color: "#1D2129"
                                    }
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                Label { text: qsTr("备注信息"); font.pixelSize: 14; color: "#1D2129" }
                                TextArea {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 80
                                    placeholderText: qsTr("输入实验备注...")
                                    font.pixelSize: 14
                                    wrapMode: TextArea.Wrap
                                    background: Rectangle { radius: 4; border.width: 1; border.color: "#E8E8E8" }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                radius: 8
                                color: "#1A59B7BE"
                                border.width: 1
                                border.color: "#4D59B7BE"
                                implicitHeight: advTip.implicitHeight + 32

                                Column {
                                    id: advTip
                                    anchors.fill: parent
                                    anchors.margins: 16
                                    spacing: 4
                                    Label { text: qsTr("高级设置说明"); font.pixelSize: 13; font.weight: Font.Medium; color: "#59B7BE" }
                                    Label { text: "• " + qsTr("iR补偿可减小溶液电阻的影响"); font.pixelSize: 12; color: "#86909C" }
                                    Label { text: "• " + qsTr("补偿比例过高可能导致系统不稳定"); font.pixelSize: 12; color: "#86909C" }
                                    Label { text: "• " + qsTr("建议保存原始数据以便后续分析"); font.pixelSize: 12; color: "#86909C" }
                                }
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            visible: !root.readOnly
            height: 1
            color: "#E8E8E8"
        }

        RowLayout {
            Layout.fillWidth: true
            visible: !root.readOnly
            Layout.preferredHeight: 64
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            spacing: 12

            Rectangle {
                Layout.preferredWidth: resetRow.implicitWidth + 32
                Layout.preferredHeight: 36
                radius: 8
                color: resetMouse.containsMouse ? "#F5F5F5" : "#FFFFFF"
                border.width: 1
                border.color: "#E8E8E8"

                Row {
                    id: resetRow
                    anchors.centerIn: parent
                    spacing: 8

                    SVG { anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; iconName: "refresh"; iconColor: "#1D2129"; strokeWidth: 1.5 }
                    Label { anchors.verticalCenter: parent.verticalCenter; text: qsTr("重置"); font.pixelSize: 14; color: "#1D2129" }
                }

                MouseArea {
                    id: resetMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.resetValues()
                }
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                Layout.preferredWidth: cancelBtn.implicitWidth + 48
                Layout.preferredHeight: 36
                radius: 8
                color: cancelMouse.containsMouse ? "#F5F5F5" : "#FFFFFF"
                border.width: 1
                border.color: "#E8E8E8"

                Label {
                    id: cancelBtn
                    anchors.centerIn: parent
                    text: qsTr("取消")
                    font.pixelSize: 14
                    color: "#1D2129"
                }

                MouseArea {
                    id: cancelMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.close()
                }
            }

            Rectangle {
                Layout.preferredWidth: saveRow.implicitWidth + 48
                Layout.preferredHeight: 36
                radius: 8
                color: saveMouse.containsMouse ? "#1A5A93" : Theme.inesaPrimaryBlue

                Row {
                    id: saveRow
                    anchors.centerIn: parent
                    spacing: 8

                    SVG { anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; iconName: "save"; iconColor: "#FFFFFF"; strokeWidth: 1.5 }
                    Label { anchors.verticalCenter: parent.verticalCenter; text: qsTr("保存参数"); font.pixelSize: 14; color: "#FFFFFF" }
                }

                MouseArea {
                    id: saveMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.saveParameters()
                }
            }
        }
    }

    MlTipsDialog {
        id: validationTipsDialog
        dialogWidth: 480
    }
}
