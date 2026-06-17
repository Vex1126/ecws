import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.ExperimentsSeq 1.0

Rectangle {
    id: root
    property int activeChannel: 0
    property string selectedSequenceId: ""
    property var sequences: []
    property int maxSequences: 10

    signal createRequested()
    signal importRequested()
    signal sequenceSelected(string sequenceId)

    radius: 8
    color: "#FFFFFF"
    border.width: 1
    border.color: "#E8E8E8"
    implicitWidth: 280
    readonly property int naturalContentHeight: 32
            + headerRow.implicitHeight
            + 16
            + (root.sequences.length === 0 ? 72 : sequenceList.implicitHeight)
            + 16
            + (limitCol.implicitHeight + 24)
    implicitHeight: naturalContentHeight

    ColumnLayout {
        id: panelLayout
        anchors.fill: parent
        anchors.margins: 16
        spacing: 16

        RowLayout {
            id: headerRow
            Layout.fillWidth: true

            Label {
                Layout.fillWidth: true
                text: qsTr("通道 %1 序列").arg(root.activeChannel + 1)
                font.pixelSize: 15
                font.weight: Font.Medium
                color: "#1D2129"
            }

            RowLayout {
                spacing: 4

                Rectangle {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 6
                    color: importMouse.containsMouse ? "#F5F5F5" : "transparent"
                    opacity: root.sequences.length >= root.maxSequences ? 0.3 : 1.0
                    SVG {
                        anchors.centerIn: parent
                        width: 16
                        height: 16
                        iconName: "upload"
                        iconColor: Theme.inesaPrimaryBlue
                    }
                    MouseArea {
                        id: importMouse
                        anchors.fill: parent
                        hoverEnabled: root.sequences.length < root.maxSequences
                        enabled: root.sequences.length < root.maxSequences
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.importRequested()
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 6
                    color: addMouse.containsMouse ? "#F5F5F5" : "transparent"
                    opacity: root.sequences.length >= root.maxSequences ? 0.3 : 1.0
                    SVG {
                        anchors.centerIn: parent
                        width: 16
                        height: 16
                        iconName: "plus"
                        iconColor: Theme.inesaPrimaryBlue
                        strokeWidth: 1.5
                    }
                    MouseArea {
                        id: addMouse
                        anchors.fill: parent
                        hoverEnabled: root.sequences.length < root.maxSequences
                        enabled: root.sequences.length < root.maxSequences
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.createRequested()
                    }
                }
            }
        }

        Item {
            id: sequenceBody
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: root.sequences.length === 0 ? 72 : sequenceList.implicitHeight
            Layout.minimumHeight: root.sequences.length === 0 ? 72 : 0

            ColumnLayout {
                id: sequenceList
                width: parent.width
                visible: root.sequences.length > 0
                spacing: 8

                Repeater {
                    model: root.sequences

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: seqCol.implicitHeight + 24
                        radius: 8
                        property var seq: modelData || {}
                        property bool selected: String(seq.id || "") === root.selectedSequenceId
                        color: selected ? "#1A206DB1" : (seqMouse.containsMouse ? "#0D206DB1" : "#33F5F5F5")
                        border.width: 1
                        border.color: selected ? Theme.inesaPrimaryBlue : "#E8E8E8"

                        ColumnLayout {
                            id: seqCol
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                Label {
                                    Layout.fillWidth: true
                                    text: String(seq.name || "")
                                    font.pixelSize: 14
                                    font.weight: Font.Medium
                                    color: "#1D2129"
                                    elide: Text.ElideRight
                                }
                                SVG {
                                    visible: seq.isLocked === true
                                    width: 14
                                    height: 14
                                    iconName: "lock"
                                    iconColor: "#FF7D00"
                                    strokeWidth: 1.5
                                }
                                Rectangle {
                                    visible: seq.isRunning === true
                                    width: 8
                                    height: 8
                                    radius: 4
                                    color: "#52C41A"
                                }
                            }

                            Label {
                                text: (seq.steps ? seq.steps.length : 0) + qsTr(" 个步骤 • ") + String(seq.createdAt || "")
                                font.pixelSize: 12
                                color: "#86909C"
                            }
                        }

                        MouseArea {
                            id: seqMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.sequenceSelected(String(seq.id || ""))
                        }
                    }
                }
            }

            Label {
                anchors.centerIn: parent
                visible: root.sequences.length === 0
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("暂无序列")
                font.pixelSize: 13
                color: "#86909C"
            }
        }

        Rectangle {
            id: limitPanel
            Layout.fillWidth: true
            Layout.preferredHeight: limitCol.implicitHeight + 24
            radius: 8
            color: "#1A36CFC9"
            border.width: 1
            border.color: "#4D36CFC9"

            ColumnLayout {
                id: limitCol
                anchors.fill: parent
                anchors.margins: 12
                spacing: 4
                Label {
                    text: qsTr("序列限制")
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: "#36CFC9"
                }
                Label {
                    Layout.fillWidth: true
                    text: qsTr("• 每通道最多%1个序列\n• 每通道同时只能执行1个序列\n• 多通道可并行执行\n• 锁定后才能执行\n• 执行中不可解锁")
                            .arg(root.maxSequences)
                    font.pixelSize: 11
                    color: "#86909C"
                    wrapMode: Text.WordWrap
                }
            }
        }
    }
}
