import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

Rectangle {
    id: root

    property var step: ({})
    property bool locked: false
    property int stepIndex: 0
    property int stepCount: 0

    signal moveUpRequested()
    signal moveDownRequested()
    signal editRequested()
    signal deleteRequested()

    readonly property string stepType: String(step.type || "")
    readonly property var stepConfig: step.config || ({})

    function stepTypeLabel() {
        switch (stepType) {
        case "method": return qsTr("方法")
        case "wait": return qsTr("Wait")
        case "loop": return qsTr("Loop")
        case "pause": return qsTr("Pause")
        case "ti-to": return qsTr("TI/TO")
        default: return stepType.toUpperCase()
        }
    }

    function stepIcon() {
        switch (stepType) {
        case "method": return "flaskConical"
        case "wait": return "clock"
        case "loop": return "refresh"
        case "pause": return "windowMinimize"
        case "ti-to": return "zap"
        default: return "list"
        }
    }

    function badgeColors() {
        switch (stepType) {
        case "method": return ({ bg: "#1A206DB1", fg: Theme.inesaPrimaryBlue, border: "#4D206DB1" })
        case "wait": return ({ bg: "#1A36CFC9", fg: "#36CFC9", border: "#4D36CFC9" })
        case "loop": return ({ bg: "#1AFF7D00", fg: "#FF7D00", border: "#4DFF7D00" })
        case "pause": return ({ bg: "#1A6B7C8F", fg: "#6B7C8F", border: "#4D6B7C8F" })
        case "ti-to": return ({ bg: "#1A52C41A", fg: "#52C41A", border: "#4D52C41A" })
        default: return ({ bg: "#33F5F5F5", fg: "#86909C", border: "#E8E8E8" })
        }
    }

    function detailSuffix() {
        if (stepType === "loop") {
            return " (→Ns" + String(stepConfig.loopTo || 0) + ", nc=" + String(stepConfig.nc || 0) + ")"
        }
        if (stepType === "wait") {
            var cond = stepConfig.waitCondition === "stable" ? qsTr("稳定") : ""
            return " (" + String(stepConfig.waitTime || 0) + "s " + cond + ")"
        }
        if (stepType === "ti-to") {
            var level = stepConfig.ttlLevel === "high" ? qsTr("高电平") : qsTr("低电平")
            return " (" + String(stepConfig.triggerType || "TI") + " " + level + ")"
        }
        if (stepType === "method") {
            var pv = stepConfig.paramValues || {}
            var keys = Object.keys(pv)
            if (keys.length > 0)
                return " (" + qsTr("%1 项参数").arg(keys.length) + ")"
        }
        return ""
    }

    radius: 8
    color: "#33F5F5F5"
    border.width: 1
    border.color: "#E8E8E8"
    implicitHeight: row.implicitHeight + 24

    RowLayout {
        id: row
        anchors.fill: parent
        anchors.margins: 12
        spacing: 12

        Rectangle {
            Layout.preferredWidth: 48
            Layout.preferredHeight: 32
            radius: 6
            color: "#F5F5F5"
            Label {
                anchors.centerIn: parent
                text: "Ns" + String(root.step.ns !== undefined ? root.step.ns : 0)
                font.pixelSize: 13
                font.weight: Font.Medium
                font.family: "Consolas, Courier New, monospace"
                color: "#1D2129"
            }
        }

        Rectangle {
            Layout.preferredHeight: 28
            Layout.preferredWidth: typeRow.implicitWidth + 24
            radius: 6
            color: badgeColors().bg
            border.width: 1
            border.color: badgeColors().border

            Row {
                id: typeRow
                anchors.centerIn: parent
                spacing: 6
                SVG {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 16
                    height: 16
                    iconName: root.stepIcon()
                    iconColor: badgeColors().fg
                    strokeWidth: 1.5
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.stepTypeLabel()
                    font.pixelSize: 13
                    font.weight: Font.Medium
                    color: badgeColors().fg
                }
            }
        }

        Label {
            Layout.fillWidth: true
            text: String(root.step.name || "") + root.detailSuffix()
            font.pixelSize: 14
            font.weight: Font.Medium
            color: "#1D2129"
            wrapMode: Text.WordWrap
        }

        RowLayout {
            visible: !root.locked
            spacing: 4

            Rectangle {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                radius: 6
                color: upMouse.containsMouse ? "#FFFFFF" : "transparent"
                opacity: root.stepIndex === 0 ? 0.3 : 1.0
                SVG {
                    anchors.centerIn: parent
                    width: 16
                    height: 16
                    iconName: "chevronUp"
                    iconColor: "#86909C"
                }
                MouseArea {
                    id: upMouse
                    anchors.fill: parent
                    hoverEnabled: root.stepIndex > 0
                    enabled: root.stepIndex > 0
                    onClicked: root.moveUpRequested()
                }
            }

            Rectangle {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                radius: 6
                color: downMouse.containsMouse ? "#FFFFFF" : "transparent"
                opacity: root.stepIndex >= root.stepCount - 1 ? 0.3 : 1.0
                SVG {
                    anchors.centerIn: parent
                    width: 16
                    height: 16
                    iconName: "chevronDown"
                    iconColor: "#86909C"
                }
                MouseArea {
                    id: downMouse
                    anchors.fill: parent
                    hoverEnabled: root.stepIndex < root.stepCount - 1
                    enabled: root.stepIndex < root.stepCount - 1
                    onClicked: root.moveDownRequested()
                }
            }

            Rectangle {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                radius: 6
                color: editMouse.containsMouse ? "#FFFFFF" : "transparent"
                SVG {
                    anchors.centerIn: parent
                    width: 16
                    height: 16
                    iconName: "pencil"
                    iconColor: "#86909C"
                }
                MouseArea {
                    id: editMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.editRequested()
                }
            }

            Rectangle {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                radius: 6
                color: delMouse.containsMouse ? "#1AF53F3F" : "transparent"
                SVG {
                    anchors.centerIn: parent
                    width: 16
                    height: 16
                    iconName: "trash"
                    iconColor: "#F53F3F"
                }
                MouseArea {
                    id: delMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.deleteRequested()
                }
            }
        }
    }
}
