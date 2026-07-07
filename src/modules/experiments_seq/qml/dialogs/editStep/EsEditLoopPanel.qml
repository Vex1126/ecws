import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.ExperimentsSeq 1.0

ColumnLayout {
    id: root
    property var host
    property var step: null

    Layout.fillWidth: true
    spacing: 16

    function commit() {
        loopToField.commitLoopTo()
    }

    Label { text: qsTr("跳转目标（Ns编号）"); font.pixelSize: 14; color: host.fgColor }
    TextField {
        id: loopToField
        Layout.fillWidth: true
        font.pixelSize: 14
        color: host.fgColor
        padding: 8
        leftPadding: 16
        rightPadding: 16
        selectByMouse: true
        inputMethodHints: Qt.ImhDigitsOnly
        validator: IntValidator { bottom: 0; top: host.loopToMax }
        background: Rectangle {
            radius: 8
            border.width: 1
            border.color: loopToField.activeFocus ? host.primaryColor : host.borderColor
            color: "#FFFFFF"
        }
        function commitLoopTo() {
            var max = host.loopToMax
            var n = parseInt(text, 10)
            if (isNaN(n))
                n = 0
            n = Math.max(0, Math.min(max, n))
            text = String(n)
            host.patchConfig({ loopTo: n })
        }
        onEditingFinished: commitLoopTo()
        onAccepted: commitLoopTo()
        Connections {
            target: host
            function onConfigReset() {
                loopToField.text = String(host.num("loopTo", 0))
            }
        }
    }
    EsFormHintLabel {
        host: root.host
        text: step ? qsTr("Loop只能向前跳转，范围：Ns0 - Ns%1").arg(Math.max(0, step.ns - 1)) : ""
    }

    EsFormNumField {
        host: root.host
        label: qsTr("额外重复次数（nc）")
        configKey: "nc"
        defaultValue: 0
        minimumValue: 0
        maximumValue: 999999
    }
    EsFormHintLabel { host: root.host; text: qsTr("总轮次 = 1 + nc（首次执行 + 额外重复）") }

    EsFormSectionCard {
        host: root.host
        title: qsTr("运行前提示")
        emphasizeTitle: true

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            EsFormCompactRadio {
                host: root.host
                checked: host.num("loopPrompt", "auto") === "manual"
                onClicked: host.patchConfig({ loopPrompt: "manual" })
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Label { text: qsTr("手动模式"); font.pixelSize: 14; color: host.fgColor }
                EsFormHintLabel { host: root.host; text: qsTr("除第一轮首次启动外，每一轮循环开始前弹出确认弹窗，必须点击确定才会启动下一轮") }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            EsFormCompactRadio {
                host: root.host
                checked: host.num("loopPrompt", "auto") === "auto"
                onClicked: host.patchConfig({ loopPrompt: "auto" })
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Label { text: qsTr("无提示"); font.pixelSize: 14; color: host.fgColor }
                EsFormHintLabel { host: root.host; text: qsTr("全自动不间断循环，无人为弹窗等待，到间隔时间自动开启下一轮") }
            }
        }
        EsFormNumField {
            host: root.host
            visible: host.num("loopPrompt", "auto") === "auto"
            label: qsTr("运行间隔时间 (s)")
            hint: qsTr("一轮循环结束到下一轮开始之间的静置等待时长；填 0 代表两轮之间无停顿、立刻连续运行")
            unit: "s"
            configKey: "loopInterval"
            defaultValue: 0
            minimumValue: 0
            maximumValue: 9999
        }
    }

    Label { text: qsTr("文件名"); font.pixelSize: 14; color: host.fgColor }
    TextField {
        id: loopFileNameField
        Layout.fillWidth: true
        font.pixelSize: 14
        color: host.fgColor
        padding: 8
        leftPadding: 16
        rightPadding: 16
        selectByMouse: true
        placeholderText: Qt.formatDateTime(new Date(), "yyyyMMddHHmmss")
        background: Rectangle {
            radius: 8
            border.width: 1
            border.color: loopFileNameField.activeFocus ? host.primaryColor : host.borderColor
            color: "#FFFFFF"
        }
        onTextEdited: host.patchConfig({ loopFileName: text })
        Connections {
            target: host
            function onConfigReset() { loopFileNameField.text = host.num("loopFileName", "") }
        }
    }
    EsFormHintLabel { host: root.host; text: qsTr("自定义基础名称，留空则自动生成时间戳（如 20260617133535）") }
    EsFormHintLabel { host: root.host; text: qsTr("每轮数据文件自动拼接序号：文件名-1、文件名-2……") }

    Label { text: qsTr("储存路径"); font.pixelSize: 14; color: host.fgColor }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        TextField {
            id: loopSavePathField
            Layout.fillWidth: true
            font.pixelSize: 14
            color: host.fgColor
            padding: 8
            leftPadding: 16
            rightPadding: 16
            selectByMouse: true
            placeholderText: "D:/测试数据"
            background: Rectangle {
                radius: 8
                border.width: 1
                border.color: loopSavePathField.activeFocus ? host.primaryColor : host.borderColor
                color: "#FFFFFF"
            }
            onTextEdited: host.patchConfig({ loopSavePath: text })
            Connections {
                target: host
                function onConfigReset() { loopSavePathField.text = host.num("loopSavePath", "") }
            }
        }
        Rectangle {
            Layout.preferredWidth: browseRow.implicitWidth + 32
            Layout.preferredHeight: 38
            radius: 8
            color: browseMouse.containsMouse ? "#EDEDED" : "#F5F5F5"
            border.width: 1
            border.color: host.borderColor
            Label { id: browseRow; anchors.centerIn: parent; text: qsTr("浏览"); font.pixelSize: 13; color: host.fgColor }
            MouseArea { id: browseMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor }
        }
    }
    EsFormHintLabel { host: root.host; text: qsTr("所有循环生成的数据文件统一保存到该目录") }
}
