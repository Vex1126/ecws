import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

Popup {
    id: root
    signal saved(var config)

    property var step: null
    property var editConfig: ({})

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 0
    width: Math.min(480, (parent ? parent.width : 480) - 40)
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - implicitHeight) / 2) : 0

    readonly property string stepType: step ? String(step.type || "") : ""
    readonly property bool canSave: stepType === "wait" || stepType === "loop" || stepType === "ti-to"

    onOpened: {
        if (!step)
            return
        var cfg = step.config || {}
        editConfig = {
            waitTime: cfg.waitTime !== undefined ? cfg.waitTime : 5,
            waitCondition: cfg.waitCondition || "time",
            loopTo: cfg.loopTo !== undefined ? cfg.loopTo : 0,
            nc: cfg.nc !== undefined ? cfg.nc : 0,
            triggerType: cfg.triggerType || "TI",
            ttlLevel: cfg.ttlLevel || "high"
        }
        syncEditorsFromConfig()
    }

    function syncEditorsFromConfig() {
        waitTimeSpin.value = editConfig.waitTime !== undefined ? editConfig.waitTime : 5
        waitConditionCombo.currentIndex = editConfig.waitCondition === "stable" ? 1 : 0
        loopToSpin.value = editConfig.loopTo !== undefined ? editConfig.loopTo : 0
        ncSpin.value = editConfig.nc !== undefined ? editConfig.nc : 0
        triggerTypeCombo.currentIndex = editConfig.triggerType === "TO" ? 1 : 0
        ttlLevelCombo.currentIndex = editConfig.ttlLevel === "low" ? 1 : 0
    }

    Overlay.modal: Rectangle { color: "#59000000" }
    background: Rectangle { radius: 8; color: "#FFFFFF"; border.width: 1; border.color: "#E8E8E8" }

    contentItem: ColumnLayout {
        spacing: 0
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 24
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                Label { text: qsTr("编辑步骤参数"); font.pixelSize: 18; font.weight: Font.Medium; color: "#1D2129" }
                Label {
                    visible: step
                    text: step ? ("Ns" + step.ns + " - " + step.name) : ""
                    font.pixelSize: 14
                    color: "#86909C"
                }
            }
            Rectangle {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                radius: 8
                color: closeMouse.containsMouse ? "#F5F5F5" : "transparent"
                SVG { anchors.centerIn: parent; width: 20; height: 20; iconName: "close"; iconColor: "#86909C" }
                MouseArea { id: closeMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.close() }
            }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: "#E8E8E8" }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.margins: 24
            spacing: 16
            visible: stepType === "wait"
            Label { text: qsTr("等待时间（秒）"); font.pixelSize: 14; color: "#1D2129" }
            SpinBox {
                id: waitTimeSpin
                Layout.fillWidth: true
                from: 0
                to: 99999
                onValueModified: editConfig = Object.assign({}, editConfig, { waitTime: value })
            }
            Label { text: qsTr("等待条件（可选）"); font.pixelSize: 14; color: "#1D2129" }
            ComboBox {
                id: waitConditionCombo
                Layout.fillWidth: true
                model: [ { t: qsTr("定时等待"), v: "time" }, { t: qsTr("等待前序稳定"), v: "stable" } ]
                textRole: "t"
                valueRole: "v"
                onActivated: editConfig = Object.assign({}, editConfig, { waitCondition: currentValue })
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.margins: 24
            spacing: 16
            visible: stepType === "loop"
            Label { text: qsTr("跳转目标（Ns编号）"); font.pixelSize: 14; color: "#1D2129" }
            SpinBox {
                id: loopToSpin
                Layout.fillWidth: true
                from: 0
                to: step ? Math.max(0, step.ns - 1) : 0
                onValueModified: editConfig = Object.assign({}, editConfig, { loopTo: value })
            }
            Label {
                text: step ? qsTr("Loop只能向前跳转，范围：Ns0 - Ns%1").arg(Math.max(0, step.ns - 1)) : ""
                font.pixelSize: 12
                color: "#86909C"
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            Label { text: qsTr("额外重复次数（nc）"); font.pixelSize: 14; color: "#1D2129" }
            SpinBox {
                id: ncSpin
                Layout.fillWidth: true
                from: 0
                to: 9999
                onValueModified: editConfig = Object.assign({}, editConfig, { nc: value })
            }
            Label { text: qsTr("总轮次 = 1 + nc（首次执行 + 额外重复）"); font.pixelSize: 12; color: "#86909C" }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.margins: 24
            spacing: 16
            visible: stepType === "pause"
            SVG { Layout.alignment: Qt.AlignHCenter; width: 48; height: 48; iconName: "windowMinimize"; iconColor: "#86909C"; opacity: 0.3 }
            Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Pause模块运行时暂停，等待手动恢复")
                font.pixelSize: 14
                color: "#86909C"
            }
            Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("无需配置参数")
                font.pixelSize: 12
                color: "#86909C"
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.margins: 24
            spacing: 16
            visible: stepType === "ti-to"
            Label { text: qsTr("触发类型"); font.pixelSize: 14; color: "#1D2129" }
            ComboBox {
                id: triggerTypeCombo
                Layout.fillWidth: true
                model: [ { t: qsTr("TI 输入触发"), v: "TI" }, { t: qsTr("TO 输出触发"), v: "TO" } ]
                textRole: "t"
                valueRole: "v"
                onActivated: editConfig = Object.assign({}, editConfig, { triggerType: currentValue })
            }
            Label { text: qsTr("TTL电平"); font.pixelSize: 14; color: "#1D2129" }
            ComboBox {
                id: ttlLevelCombo
                Layout.fillWidth: true
                model: [ { t: qsTr("高电平"), v: "high" }, { t: qsTr("低电平"), v: "low" } ]
                textRole: "t"
                valueRole: "v"
                onActivated: editConfig = Object.assign({}, editConfig, { ttlLevel: currentValue })
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.margins: 24
            spacing: 12
            visible: stepType === "method"
            SVG { Layout.alignment: Qt.AlignHCenter; width: 48; height: 48; iconName: "flaskConical"; iconColor: Theme.inesaPrimaryBlue; opacity: 0.5 }
            Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: step ? step.name : ""
                font.pixelSize: 14
                font.weight: Font.Medium
                color: "#1D2129"
            }
            Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("方法步骤参数请在序列编辑器中配置")
                font.pixelSize: 13
                color: "#86909C"
            }
            Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("点击步骤行的编辑按钮打开方法参数编辑器")
                font.pixelSize: 12
                color: "#86909C"
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: "#E8E8E8" }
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
                border.color: "#E8E8E8"
                Label { anchors.centerIn: parent; text: qsTr("取消"); font.pixelSize: 14; color: "#1D2129" }
                MouseArea { id: cancelMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.close() }
            }
            Rectangle {
                visible: root.canSave
                Layout.preferredWidth: 96
                Layout.preferredHeight: 36
                radius: 8
                color: saveMouse.containsMouse ? "#1A5A93" : Theme.inesaPrimaryBlue
                Label { anchors.centerIn: parent; text: qsTr("保存"); font.pixelSize: 14; color: "#FFFFFF" }
                MouseArea {
                    id: saveMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: { root.saved(editConfig); root.close() }
                }
            }
        }
    }
}
