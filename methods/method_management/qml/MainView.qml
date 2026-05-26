import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import Ms.MethodManagement 1.0

Item {
    id: root
    anchors.fill: parent

    MethodManagementPlugin {
        id: methodPlugin
    }


    ModulePanel {
        anchors.fill: parent
        title: qsTr("方法管理")
        iconColor: "#2a7fd4"

        RowLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 12

            ListView {
                id: methodListView
                Layout.preferredWidth: 280
                Layout.fillHeight: true
                clip: true
                model: methodsModel

                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    width: methodListView.width
                    height: 46
                    color: index === methodListView.currentIndex ? "#E3F2FD" : (ma.containsMouse ? "#F5F5F5" : "transparent")

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        spacing: 2
                        Text { text: modelData.methodNameCn || ""; font.pixelSize: 12; color: "#333333" }
                        Text { text: modelData.methodCode || ""; font.pixelSize: 10; color: "#666666" }
                    }

                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            methodListView.currentIndex = index
                            root.selectedMethod = modelData
                            root.reloadParams()
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: "#FFFFFF"
                border.color: "#E0E0E0"
                radius: 4

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        text: root.selectedMethod ? (root.selectedMethod.methodNameCn + " (" + root.selectedMethod.methodCode + ")") : qsTr("请选择方法")
                        font.pixelSize: 13
                        font.bold: true
                        color: "#333333"
                        elide: Text.ElideRight
                    }

                    ScrollView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true

                        Column {
                            width: parent.width
                            spacing: 8

                            Repeater {
                                model: paramGroups

                                delegate: Item {
                                    required property var modelData
                                    width: parent.width
                                    height: groupColumn.implicitHeight
                                    property bool expanded: true

                                    Column {
                                        id: groupColumn
                                        width: parent.width
                                        spacing: 6

                                        Rectangle {
                                            width: parent.width
                                            height: 32
                                            radius: 4
                                            color: "#F3F6FA"
                                            border.color: "#E0E0E0"

                                            Row {
                                                anchors.fill: parent
                                                anchors.leftMargin: 8
                                                anchors.rightMargin: 8
                                                spacing: 8

                                                Text {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: expanded ? "▾" : "▸"
                                                    font.pixelSize: 12
                                                    color: "#666666"
                                                }
                                                Text {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: modelData.title || qsTr("未分组")
                                                    font.pixelSize: 11
                                                    font.bold: true
                                                    color: "#333333"
                                                }
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                onClicked: expanded = !expanded
                                            }
                                        }

                                        Column {
                                            width: parent.width
                                            spacing: 6
                                            visible: expanded

                                            Repeater {
                                                model: modelData.items || []

                                                delegate: Rectangle {
                                                    required property var modelData
                                                    width: parent.width
                                                    height: 44
                                                    radius: 4
                                                    color: "#FAFAFA"
                                                    border.color: "#EAEAEA"

                                                    property string pCode: modelData.paramCode || ""
                                                    property string pType: (modelData.dataType || "").toLowerCase()
                                                    property var pOptions: modelData.options || []

                                                    RowLayout {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: 8
                                                        anchors.rightMargin: 8
                                                        spacing: 10

                                                        Row {
                                                            Layout.preferredWidth: 280
                                                            Layout.alignment: Qt.AlignVCenter
                                                            spacing: 0

                                                            Text {
                                                                textFormat: Text.RichText
                                                                text: (modelData.paramName || "")
                                                                      + (modelData.unit ? ("(" + modelData.unit + ")") : "")
                                                                      + (modelData.isRequired ? "<font color=\"#D32F2F\">*</font>" : "")
                                                                font.pixelSize: 11
                                                                color: "#333333"
                                                                width: 200
                                                                elide: Text.ElideRight
                                                            }
                                                        }

                                                        Loader {
                                                            Layout.fillWidth: true
                                                            Layout.alignment: Qt.AlignVCenter
                                                            sourceComponent: (pType === "bool") ? boolEditor
                                                                : ((pOptions.length > 0 || modelData.valueDomainType === "enum" || modelData.uiComponent === "select") ? enumEditor
                                                                : textEditor)
                                                        }
                                                    }

                                                    Component {
                                                        id: textEditor
                                                        TextField {
                                                            Layout.fillWidth: true
                                                            text: root.valueText(pCode, modelData.defaultValue || "")
                                                            enabled: modelData.isEditable !== 0
                                                            placeholderText: root.rangePlaceholder(modelData)
                                                            onTextChanged: root.paramValues[pCode] = text
                                                            Component.onCompleted: root.ensureDefault(pCode, text)
                                                        }
                                                    }

                                                    Component {
                                                        id: enumEditor
                                                        ComboBox {
                                                            Layout.fillWidth: true
                                                            model: pOptions
                                                            textRole: "label"
                                                            valueRole: "value"
                                                            enabled: modelData.isEditable !== 0
                                                            onActivated: root.paramValues[pCode] = currentValue
                                                            Component.onCompleted: {
                                                                var dv = root.valueText(pCode, modelData.defaultValue || "")
                                                                var idx = -1
                                                                for (var i = 0; i < model.length; ++i) {
                                                                    if (String(model[i].value) === String(dv)) {
                                                                        idx = i
                                                                        break
                                                                    }
                                                                }
                                                                if (idx < 0 && model.length > 0) {
                                                                    for (var j = 0; j < model.length; ++j) {
                                                                        if (model[j].isDefault) {
                                                                            idx = j
                                                                            break
                                                                        }
                                                                    }
                                                                }
                                                                currentIndex = idx >= 0 ? idx : (model.length > 0 ? 0 : -1)
                                                                if (currentIndex >= 0)
                                                                    root.paramValues[pCode] = currentValue
                                                            }
                                                        }
                                                    }

                                                    Component {
                                                        id: boolEditor
                                                        Switch {
                                                            checked: root.paramValues[pCode] === true || String(root.paramValues[pCode]) === "true" || String(root.paramValues[pCode]) === "1"
                                                            enabled: modelData.isEditable !== 0
                                                            onToggled: root.paramValues[pCode] = checked
                                                            Component.onCompleted: {
                                                                if (root.paramValues[pCode] === undefined)
                                                                    root.paramValues[pCode] = checked
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        color: "#D32F2F"
                        font.pixelSize: 10
                        wrapMode: Text.WordWrap
                        text: [validationText, dispatchText].filter(function (s) {
                            return s && s.length > 0
                        }).join("\n")
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Item { Layout.fillWidth: true }
                        Button {
                            text: qsTr("校验参数")
                            onClicked: root.runValidation()
                        }
                        Button {
                            text: qsTr("一键下发CV")
                            onClicked: root.dispatchCv()
                        }
                    }
                }
            }
        }
    }

    property var methodsModel: []
    property var paramsModel: []
    property var paramGroups: []
    property var selectedMethod: null
    property var paramValues: ({})
    property string validationText: ""
    property string dispatchText: ""
    property var equipmentConn: null
    property int lastCvResultSeq: -1

    function findObjectByName(rootObj, wantedName) {
        if (!rootObj)
            return null
        if (rootObj.objectName !== undefined && String(rootObj.objectName) === wantedName)
            return rootObj
        var kids = rootObj.children || []
        for (var i = 0; i < kids.length; ++i) {
            var f = findObjectByName(kids[i], wantedName)
            if (f)
                return f
        }
        return null
    }

    function valueText(code, defaultValue) {
        var v = paramValues[code]
        if (v === undefined || v === null || v === "")
            return defaultValue !== undefined ? String(defaultValue) : ""
        return String(v)
    }

    function ensureDefault(code, value) {
        if (paramValues[code] === undefined)
            paramValues[code] = value
    }

    function rangePlaceholder(param) {
        var minV = (param.methodMin !== undefined && param.methodMin !== null && String(param.methodMin).length > 0) ? param.methodMin : param.standardMin
        var maxV = (param.methodMax !== undefined && param.methodMax !== null && String(param.methodMax).length > 0) ? param.methodMax : param.standardMax
        if (minV !== undefined && minV !== null && maxV !== undefined && maxV !== null)
            return String(minV) + " ~ " + String(maxV)
        if (minV !== undefined && minV !== null)
            return ">= " + String(minV)
        if (maxV !== undefined && maxV !== null)
            return "<= " + String(maxV)
        return ""
    }

    function rebuildGroups() {
        var groups = []
        var groupMap = {}
        for (var i = 0; i < paramsModel.length; ++i) {
            var p = paramsModel[i]
            var tab = p.tabName ? String(p.tabName) : ""
            var group = p.groupName ? String(p.groupName) : ""
            var title = (tab.length > 0 ? tab : qsTr("默认页签")) + "/" + (group.length > 0 ? group : qsTr("默认分组"))
            if (!groupMap[title]) {
                groupMap[title] = { title: title, items: [] }
                groups.push(groupMap[title])
            }
            groupMap[title].items.push(p)
        }
        paramGroups = groups
    }

    function reloadParams() {
        paramValues = ({})
        validationText = ""
        dispatchText = ""
        if (!selectedMethod || !selectedMethod.id) {
            paramsModel = []
            paramGroups = []
            return
        }
        paramsModel = methodPlugin.methodParams(selectedMethod.id)
        rebuildGroups()
    }

    function runValidation() {
        if (!selectedMethod || !selectedMethod.id)
            return
        var res = methodPlugin.validateConfig(selectedMethod.id, paramValues)
        if (res.ok) {
            validationText = qsTr("校验通过")
            return
        }
        var msgs = []
        var errs = res.errors || []
        for (var i = 0; i < errs.length; ++i) {
            msgs.push("- " + (errs[i].message || "参数校验失败"))
        }
        validationText = msgs.join("\n")
    }

    function dispatchCv() {
        dispatchText = ""
        if (!selectedMethod || !selectedMethod.id) {
            dispatchText = qsTr("请先选择方法")
            return
        }
        if (String(selectedMethod.methodCode || "").toUpperCase() !== "CV") {
            dispatchText = qsTr("当前仅支持CV方法一键下发")
            return
        }

        var gen = methodPlugin.generateMethodParams(selectedMethod.id, paramValues)
        if (!gen.ok) {
            var errs = gen.errors || []
            var msgs = []
            for (var i = 0; i < errs.length; ++i)
                msgs.push("- " + (errs[i].message || "参数生成失败"))
            dispatchText = qsTr("下发前参数检查失败:\n") + msgs.join("\n")
            return
        }

        var reqId = ""
        if (typeof daemonShell !== "undefined" && daemonShell
                && daemonShell.requestWorkstationApplyCvConfig) {
            reqId = daemonShell.requestWorkstationApplyCvConfig(gen.values || {}, 5000)
        } else {
            if (!equipmentConn) {
                var hostRoot = root.Window.window ? root.Window.window.contentItem : null
                equipmentConn = findObjectByName(hostRoot, "globalEquipmentConn")
            }
            if (equipmentConn && equipmentConn.workstationApplyCvConfig)
                reqId = equipmentConn.workstationApplyCvConfig(gen.values || {}, 5000)
        }
        if (!reqId || String(reqId).length === 0) {
            dispatchText = qsTr("下发失败：设备联通进程未就绪或 IPC 转发失败")
            return
        }
        dispatchText = qsTr("已下发CV配置，请求ID: ") + String(reqId).slice(0, 8) + qsTr("（请在设备联通日志查看执行结果）")
    }

    function applyCvResultPayload(payloadObj) {
        if (!payloadObj || payloadObj.command !== "applyCvConfigResult")
            return
        var actual = payloadObj.actualParams || {}
        var diffs = payloadObj.diffs || []
        for (var k in actual) {
            if (Object.prototype.hasOwnProperty.call(actual, k))
                paramValues[k] = actual[k]
        }
        var rid = String(payloadObj.requestId || "")
        if (diffs.length === 0) {
            dispatchText = qsTr("回读完成[%1]：无差异，UI已按GetConfigureResponse更新").arg(rid.slice(0, 8))
            return
        }
        var msg = [qsTr("回读完成[%1]：发现%2项差异，UI已按GetConfigureResponse更新")
                    .arg(rid.slice(0, 8)).arg(diffs.length)]
        for (var i = 0; i < diffs.length; ++i) {
            var d = diffs[i] || {}
            msg.push("- " + String(d.key || "") + ": " + String(d.expected) + " -> " + String(d.actual))
        }
        dispatchText = msg.join("\n")
    }

    Connections {
        target: root.Window.window ? root.Window.window : null
        function onWorkstationCvResultSeqChanged() {
            if (!root.Window.window)
                return
            var seq = root.Window.window.workstationCvResultSeq
            if (seq === lastCvResultSeq)
                return
            lastCvResultSeq = seq
            var txt = root.Window.window.workstationCvResultJson || ""
            if (!txt || txt.length === 0)
                return
            try {
                var obj = JSON.parse(txt)
                applyCvResultPayload(obj)
            } catch (e) {
                dispatchText = qsTr("回读结果解析失败: ") + String(e)
            }
        }
    }

    Component.onCompleted: {
        var hostRoot = root.Window.window ? root.Window.window.contentItem : null
        equipmentConn = findObjectByName(hostRoot, "globalEquipmentConn")
        methodsModel = methodPlugin.methodList()
        if (methodsModel.length > 0) {
            methodListView.currentIndex = 0
            selectedMethod = methodsModel[0]
            reloadParams()
        }
    }
}
