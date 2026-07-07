import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.PrimaryUI 1.0

Rectangle {
    id: root
    color: "#FFFFFF"
    radius: Theme.radiusMedium
    border.width: 1
    border.color: "#DCE3EB"
    property int panelPadding: 20
    property int panelSpacing: 12
    property int cardHeight: 122
    property int headerHeight: 24
    property int emptyStateHeight: 20
    readonly property int itemCount: displayRecords.length
    implicitHeight: panelPadding * 2 + headerHeight
                    + (itemCount > 0
                       ? itemCount * (cardHeight + panelSpacing)
                       : panelSpacing + emptyStateHeight)

    signal actionTriggered(string actionId)
    property var records: []
    readonly property var mockRecords: [
        { id: "EXP-20260430001", name: qsTr("锂离子电池循环伏安测试"), method: "CV-Standard", device: "CHI-760E-01", operator: qsTr("张研究员"), startTime: "2026-04-30 09:15:23", duration: qsTr("45分钟"), status: "completed" },
        { id: "EXP-20260430002", name: qsTr("电化学阻抗谱分析"), method: "EIS-FullRange", device: "CHI-760E-02", operator: qsTr("李工程师"), startTime: "2026-04-30 10:30:12", duration: qsTr("32分钟"), status: "completed" },
        { id: "EXP-20260429015", name: qsTr("恒流充放电循环测试"), method: "GCD-LongCycle", device: "CHI-760E-01", operator: qsTr("王博士"), startTime: "2026-04-29 14:20:45", duration: qsTr("2小时15分钟"), status: "completed" },
        { id: "EXP-20260429014", name: qsTr("差分脉冲伏安法测定"), method: "DPV-HighPrecision", device: "CHI-760E-01", operator: qsTr("张研究员"), startTime: "2026-04-29 16:45:30", duration: qsTr("28分钟"), status: "completed" }
    ]

    readonly property var displayRecords: {
        if (!records || records.length === 0)
            return mockRecords
        var rows = []
        for (var i = 0; i < records.length; ++i) {
            var r = records[i] || {}
            rows.push({
                id: String(r.id || r.task_code || ("EXP-" + (i + 1))),
                name: String(r.name || r.task_name || "-"),
                method: String(r.method || r.method_name || "-"),
                device: String(r.device || r.device_name || r.device_code || "-"),
                operator: String(r.operator || r.operator_name || "-"),
                startTime: String(r.startTime || r.occurred_at || "-"),
                duration: String(r.duration || r.duration_text || "-"),
                status: String(r.status || r.task_status || "completed")
            })
        }
        return rows
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            SVG {
                Layout.preferredWidth: 20
                Layout.preferredHeight: 20
                iconName: "fileText"
                iconColor: Theme.inesaPrimaryBlue
                strokeWidth: 1.5
            }

            Label {
                Layout.fillWidth: true
                text: qsTr("最近实验记录")
                font.pixelSize: 16
                font.weight: Font.Medium
                color: Theme.textPrimary
            }

            ToolButton {
                flat: true
                text: qsTr("查看全部 →")
                font.pixelSize: 12
                contentItem: Text {
                    text: parent.text
                    font: parent.font
                    color: Theme.inesaPrimaryBlue
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                onClicked: root.actionTriggered("proc_explorer")
            }
        }

        Repeater {
            model: root.displayRecords

            delegate: Rectangle {
                required property var modelData

                Layout.fillWidth: true
                Layout.preferredHeight: 122
                radius: 8
                color: "#F8FAFD"
                border.width: 1
                border.color: recMouse.containsMouse ? "#8CB6E9" : "#E2E8F0"

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Label {
                                text: String(modelData.id || "-")
                                font.pixelSize: 12
                                color: Theme.textSecondary
                            }

                            Rectangle {
                                radius: 4
                                border.width: 1
                                border.color: "#86EFAC"
                                color: "#DCFCE7"
                                implicitHeight: 20
                                implicitWidth: 50

                                Label {
                                    anchors.centerIn: parent
                                    text: qsTr("已完成")
                                    font.pixelSize: 12
                                    color: Theme.successColor
                                    font.weight: Font.Medium
                                }
                            }
                        }

                        Label {
                            Layout.fillWidth: true
                            text: String(modelData.name || "-")
                            font.pixelSize: 14
                            font.weight: Font.Medium
                            color: Theme.textPrimary
                            elide: Text.ElideRight
                        }

                        Flow {
                            Layout.fillWidth: true
                            spacing: 12

                            Repeater {
                                model: [
                                    { icon: "flaskConical", text: String(modelData.method || "-") },
                                    { icon: "database", text: String(modelData.device || "-") },
                                    { icon: "user", text: String(modelData.operator || "-") },
                                    { icon: "clock", text: String(modelData.startTime || "-") },
                                    { icon: "activity", text: qsTr("耗时 ") + String(modelData.duration || "-") }
                                ]

                                delegate: Row {
                                    required property var modelData
                                    spacing: 4

                                    SVG {
                                        width: 14
                                        height: 14
                                        iconName: modelData.icon
                                        iconColor: Theme.textSecondary
                                        strokeWidth: 1.5
                                    }

                                    Label {
                                        text: modelData.text
                                        font.pixelSize: 12
                                        color: Theme.textSecondary
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        radius: 6
                        color: downloadMouse.containsMouse ? "#EEF2F7" : "transparent"

                        SVG {
                            anchors.centerIn: parent
                            width: 16
                            height: 16
                            iconName: "download"
                            iconColor: Theme.textSecondary
                            strokeWidth: 1.5
                        }

                        MouseArea {
                            id: downloadMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.actionTriggered("proc_explorer")
                        }
                    }
                }

                MouseArea {
                    id: recMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.actionTriggered("proc_explorer")
                }
            }
        }

        Label {
            Layout.fillWidth: true
            visible: root.displayRecords.length === 0
            text: qsTr("暂无实验记录")
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: 12
            color: Theme.textDisabled
        }

    }
}

