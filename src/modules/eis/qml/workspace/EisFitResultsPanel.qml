import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

/**
 * DearEIS create_results_tables: Parameters, Statistics, Settings — stacked, single scroll.
 */
Item {
    id: root

    property var parameterRows: []
    property var statisticsRows: []
    property var settingsRows: []
    property bool hasFitResult: false
    property bool hasFitMask: false
    property string fitValidityMessage: ""

    signal applyFittedAsInitialRequested()
    signal applySettingsRequested()
    signal applyMaskRequested()

    readonly property int rowHeight: 26
    readonly property int sectionTitleHeight: 28

    function sectionTableHeight(rowCount) {
        var n = Math.max(1, rowCount)
        return 28 + n * rowHeight
    }

    Flickable {
        id: flick
        anchors.fill: parent
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: width
        contentHeight: contentCol.height + 8

        ScrollBar.vertical: ScrollBar {
            parent: root
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.rightMargin: 2
            policy: flick.contentHeight > flick.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
        }

        Column {
            id: contentCol
            width: flick.width
            spacing: 12

            Rectangle {
                width: parent.width
                visible: root.fitValidityMessage.length > 0
                height: visible ? validityWrap.implicitHeight + 16 : 0
                radius: 4
                color: "#FFF8E6"
                border.color: "#F0C674"
                border.width: 1

                RowLayout {
                    id: validityWrap
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 8
                    Label {
                        Layout.fillWidth: true
                        text: root.fitValidityMessage
                        wrapMode: Text.WordWrap
                        font.pixelSize: 11
                        color: "#8A6D1A"
                    }
                }
            }

            // --- Parameters ---
            Label {
                width: parent.width
                height: root.sectionTitleHeight
                text: qsTr("参数")
                font.pixelSize: 13
                font.weight: Font.Medium
                color: Theme.textPrimary
                verticalAlignment: Text.AlignVCenter
            }

            Rectangle {
                width: parent.width
                height: root.sectionTableHeight(root.parameterRows.length > 0 ? root.parameterRows.length : 1)
                color: "#FFFFFF"
                border.color: "#D5DEE8"
                border.width: 1
                radius: 4
                clip: true

                Column {
                    width: parent.width
                    spacing: 0

                    Rectangle {
                        width: parent.width
                        height: 28
                        color: "#EEF2F6"
                        border.color: "#D5DEE8"
                        border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 6
                            anchors.rightMargin: 6
                            spacing: 4
                            Label { Layout.preferredWidth: 56; text: qsTr("元件"); font.pixelSize: 10; color: Theme.textSecondary; font.weight: Font.Medium; elide: Text.ElideRight }
                            Label { Layout.preferredWidth: 36; text: qsTr("参数"); font.pixelSize: 10; color: Theme.textSecondary; font.weight: Font.Medium; elide: Text.ElideRight }
                            Label { Layout.fillWidth: true; text: qsTr("数值"); font.pixelSize: 10; color: Theme.textSecondary; font.weight: Font.Medium; elide: Text.ElideRight }
                            Label { Layout.preferredWidth: 52; text: qsTr("标准误"); font.pixelSize: 10; color: Theme.textSecondary; font.weight: Font.Medium; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight }
                            Label { Layout.preferredWidth: 44; text: qsTr("误差%"); font.pixelSize: 10; color: Theme.textSecondary; font.weight: Font.Medium; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight }
                            Label { Layout.preferredWidth: 28; text: qsTr("固定"); font.pixelSize: 10; color: Theme.textSecondary; font.weight: Font.Medium; horizontalAlignment: Text.AlignHCenter }
                        }
                    }

                    Repeater {
                        model: root.parameterRows.length > 0 ? root.parameterRows : [{ element: "", parameter: "", value: qsTr("执行拟合后显示参数"), error: "", stderr: "", fixed: false, limited: false }]

                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            width: parent.width
                            height: root.rowHeight
                            color: modelData.limited ? "#FFF4E5"
                                : (index % 2 === 0 ? "#FFFFFF" : "#F8FAFD")
                            border.color: modelData.limited ? "#F5D9A8" : "#E8EDF3"
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 6
                                anchors.rightMargin: 6
                                spacing: 4
                                Label {
                                    Layout.preferredWidth: 56
                                    text: modelData.element || ""
                                    font.pixelSize: 11
                                    color: root.parameterRows.length > 0 ? Theme.textPrimary : Theme.textDisabled
                                    elide: Text.ElideRight
                                }
                                Label {
                                    Layout.preferredWidth: 36
                                    text: modelData.parameter || ""
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                }
                                Label {
                                    Layout.fillWidth: true
                                    text: modelData.value || ""
                                    font.pixelSize: 11
                                    font.italic: modelData.fixed === true
                                    color: modelData.fixed === true ? Theme.textSecondary
                                        : (root.parameterRows.length > 0 ? Theme.textPrimary : Theme.textDisabled)
                                    elide: Text.ElideRight
                                }
                                Label {
                                    Layout.preferredWidth: 52
                                    text: modelData.stderr || "-"
                                    font.pixelSize: 11
                                    horizontalAlignment: Text.AlignRight
                                    elide: Text.ElideRight
                                }
                                Label {
                                    Layout.preferredWidth: 44
                                    text: modelData.error || ""
                                    font.pixelSize: 11
                                    horizontalAlignment: Text.AlignRight
                                    elide: Text.ElideRight
                                }
                                Label {
                                    Layout.preferredWidth: 28
                                    text: modelData.fixed === true ? "\u2713" : ""
                                    font.pixelSize: 11
                                    horizontalAlignment: Text.AlignHCenter
                                    color: Theme.textSecondary
                                }
                            }
                        }
                    }
                }
            }

            Button {
                width: parent.width
                text: qsTr("将拟合值用作初值")
                implicitHeight: 28
                enabled: root.hasFitResult
                onClicked: root.applyFittedAsInitialRequested()
            }

            Rectangle {
                width: parent.width
                height: 1
                color: "#E2E8F0"
            }

            // --- Statistics ---
            Label {
                width: parent.width
                height: root.sectionTitleHeight
                text: qsTr("统计")
                font.pixelSize: 13
                font.weight: Font.Medium
                color: Theme.textPrimary
                verticalAlignment: Text.AlignVCenter
            }

            Rectangle {
                width: parent.width
                height: root.sectionTableHeight(Math.max(1, root.statisticsRows.length))
                color: "#FFFFFF"
                border.color: "#D5DEE8"
                border.width: 1
                radius: 4
                clip: true

                Column {
                    width: parent.width
                    spacing: 0

                    Rectangle {
                        width: parent.width
                        height: 28
                        color: "#EEF2F6"
                        border.color: "#D5DEE8"
                        border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            Label { Layout.preferredWidth: 120; text: qsTr("标签"); font.pixelSize: 11; color: Theme.textSecondary; font.weight: Font.Medium }
                            Label { Layout.fillWidth: true; text: qsTr("数值"); font.pixelSize: 11; color: Theme.textSecondary; font.weight: Font.Medium }
                        }
                    }

                    Repeater {
                        model: root.statisticsRows.length > 0 ? root.statisticsRows : [{ label: "-", value: "-" }]

                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            width: parent.width
                            height: root.rowHeight
                            color: index % 2 === 0 ? "#FFFFFF" : "#F8FAFD"
                            border.color: "#E8EDF3"
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                Label { Layout.preferredWidth: 120; text: modelData.label || ""; font.pixelSize: 12; color: Theme.textPrimary }
                                Label { Layout.fillWidth: true; text: modelData.value || ""; font.pixelSize: 12; color: Theme.textPrimary; elide: Text.ElideRight }
                            }
                        }
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: "#E2E8F0"
            }

            // --- Settings ---
            Label {
                width: parent.width
                height: root.sectionTitleHeight
                text: qsTr("设置")
                font.pixelSize: 13
                font.weight: Font.Medium
                color: Theme.textPrimary
                verticalAlignment: Text.AlignVCenter
            }

            Rectangle {
                width: parent.width
                height: root.sectionTableHeight(Math.max(1, root.settingsRows.length))
                color: "#FFFFFF"
                border.color: "#D5DEE8"
                border.width: 1
                radius: 4
                clip: true

                Column {
                    width: parent.width
                    spacing: 0

                    Rectangle {
                        width: parent.width
                        height: 28
                        color: "#EEF2F6"
                        border.color: "#D5DEE8"
                        border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            Label { Layout.preferredWidth: 120; text: qsTr("标签"); font.pixelSize: 11; color: Theme.textSecondary; font.weight: Font.Medium }
                            Label { Layout.fillWidth: true; text: qsTr("数值"); font.pixelSize: 11; color: Theme.textSecondary; font.weight: Font.Medium }
                        }
                    }

                    Repeater {
                        model: root.settingsRows

                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            width: parent.width
                            height: root.rowHeight
                            color: index % 2 === 0 ? "#FFFFFF" : "#F8FAFD"
                            border.color: "#E8EDF3"
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                Label { Layout.preferredWidth: 120; text: modelData.label || ""; font.pixelSize: 12; elide: Text.ElideRight }
                                Label { Layout.fillWidth: true; text: modelData.value || ""; font.pixelSize: 12; elide: Text.ElideRight }
                            }
                        }
                    }
                }
            }

            RowLayout {
                width: parent.width
                spacing: 8
                Button {
                    Layout.fillWidth: true
                    text: qsTr("应用设置")
                    implicitHeight: 28
                    enabled: root.hasFitResult
                    onClicked: root.applySettingsRequested()
                }
                Button {
                    Layout.fillWidth: true
                    text: qsTr("应用掩码")
                    implicitHeight: 28
                    enabled: root.hasFitResult && root.hasFitMask
                    ToolTip.visible: hovered && !enabled && root.hasFitResult
                    ToolTip.text: qsTr("该拟合结果未保存 Mask 快照。")
                    onClicked: root.applyMaskRequested()
                }
            }

            Item { width: 1; height: 8 }
        }
    }
}
