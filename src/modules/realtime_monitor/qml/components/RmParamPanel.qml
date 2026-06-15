import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

Item {
    id: root

    property var step: null

    readonly property color fgColor: "#1D2129"
    readonly property color mutedColor: "#86909C"
    readonly property color borderColor: "#E8E8E8"
    readonly property bool hasStep: root.step && Object.keys(root.step).length > 0

    function badgeInfo(type, methodId) {
        var mid = String(methodId || "")
        if (mid.indexOf("PRE-") === 0) return ({ label: qsTr("预处理"), color: "#722ED1", icon: "activity" })
        if (mid.indexOf("ELE-") === 0) return ({ label: qsTr("活化"), color: "#FA8C16", icon: "sparkles" })
        if (mid.indexOf("PER-") === 0) return ({ label: qsTr("外设"), color: "#13C2C2", icon: "rotateCw" })
        switch (String(type || "")) {
        case "wait": return ({ label: "Wait", color: "#36CFC9", icon: "clock" })
        case "loop": return ({ label: "Loop", color: "#FF7D00", icon: "repeat" })
        case "pause": return ({ label: "Pause", color: "#86909C", icon: "pause" })
        case "ti-to": return ({ label: "TI/TO", color: "#00B42A", icon: "zap" })
        case "step": return ({ label: "Step", color: "#165DFF", icon: "trendingUp" })
        default: return ({ label: qsTr("方法"), color: "#165DFF", icon: "flaskConical" })
        }
    }

    function configRows() {
        if (!root.step || !root.step.config)
            return []
        var cfg = root.step.config
        var keys = Object.keys(cfg)
        var rows = []
        for (var i = 0; i < keys.length; ++i)
            rows.push({ key: keys[i], value: cfg[keys[i]] })
        return rows
    }

    StackLayout {
        anchors.fill: parent
        currentIndex: root.hasStep ? 1 : 0

        // 空状态
        Item {
            ColumnLayout {
                anchors.centerIn: parent
                width: Math.min(parent.width - 24, 180)
                spacing: 12
                SVG {
                    Layout.alignment: Qt.AlignHCenter
                    width: 40
                    height: 40
                    iconName: "info"
                    iconColor: "#86909C"
                    opacity: 0.3
                }
                Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: qsTr("点击左侧步骤查看参数")
                    font.pixelSize: 13
                    color: "#86909C"
                }
            }
        }

        // 步骤详情
        ColumnLayout {
            spacing: 0

            // 步骤头（对齐 TSX ParamPanel header）
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: stepHeaderCol.height + 32

                Column {
                    id: stepHeaderCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 16
                    spacing: 8

                    RowLayout {
                        width: parent.width
                        spacing: 8
                        SVG {
                            Layout.preferredWidth: 16
                            Layout.preferredHeight: 16
                            iconName: root.badgeInfo(root.step ? root.step.type : "", root.step ? root.step.methodId : "").icon
                            iconColor: root.badgeInfo(root.step ? root.step.type : "", root.step ? root.step.methodId : "").color
                        }
                        Label {
                            Layout.fillWidth: true
                            text: String(root.step ? root.step.name || "" : "")
                            font.pixelSize: 14
                            font.weight: Font.Medium
                            color: root.fgColor
                            wrapMode: Text.WordWrap
                            maximumLineCount: 3
                        }
                    }

                    RowLayout {
                        width: parent.width
                        spacing: 8
                        Label {
                            text: "Ns" + String(root.step ? root.step.ns : 0)
                            font.pixelSize: 11
                            font.family: "Consolas, monospace"
                            color: root.mutedColor
                        }
                        Rectangle {
                            radius: 4
                            color: root.badgeInfo(root.step ? root.step.type : "", root.step ? root.step.methodId : "").color + "26"
                            border.width: 1
                            border.color: root.badgeInfo(root.step ? root.step.type : "", root.step ? root.step.methodId : "").color + "80"
                            implicitHeight: 18
                            implicitWidth: badgeLabel.implicitWidth + 12
                            Label {
                                id: badgeLabel
                                anchors.centerIn: parent
                                text: root.badgeInfo(root.step ? root.step.type : "", root.step ? root.step.methodId : "").label
                                font.pixelSize: 10
                                color: root.badgeInfo(root.step ? root.step.type : "", root.step ? root.step.methodId : "").color
                            }
                        }
                    }
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 1
                    color: root.borderColor
                }
            }

            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 0
                clip: true
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                contentWidth: availableWidth

                Column {
                    width: parent.width
                    topPadding: 8
                    bottomPadding: 16
                    leftPadding: 16
                    rightPadding: 16
                    spacing: 0

                    Label {
                        visible: root.configRows().length === 0
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        topPadding: 16
                        text: qsTr("暂无已配置参数")
                        font.pixelSize: 13
                        color: root.mutedColor
                        wrapMode: Text.WordWrap
                    }

                    Repeater {
                        model: root.configRows()
                        delegate: Item {
                            width: parent.width
                            height: 40

                            Row {
                                width: parent.width
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 8

                                Label {
                                    width: Math.max(0, (parent.width - 8) * 0.42)
                                    text: modelData.key
                                    font.pixelSize: 12
                                    color: root.mutedColor
                                    elide: Text.ElideRight
                                }

                                Label {
                                    width: Math.max(0, (parent.width - 8) * 0.58)
                                    horizontalAlignment: Text.AlignRight
                                    text: String(modelData.value)
                                    font.pixelSize: 12
                                    color: root.fgColor
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                }
                            }

                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: 1
                                color: root.borderColor
                            }
                        }
                    }
                }
            }
        }
    }
}
