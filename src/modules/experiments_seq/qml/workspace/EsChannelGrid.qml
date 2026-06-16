import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.ExperimentsSeq 1.0

Rectangle {
    id: root
    property int activeChannel: 0
    property int availableChannels: 3
    property int totalChannels: 16
    signal channelSelected(int channel)

    radius: 8
    color: "#FFFFFF"
    border.width: 1
    border.color: "#E8E8E8"
    implicitHeight: content.implicitHeight + 32

    ColumnLayout {
        id: content
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        RowLayout {
            spacing: 8
            Label {
                text: qsTr("通道选择")
                font.pixelSize: 14
                font.weight: Font.Medium
                color: "#1D2129"
            }
            Label {
                text: qsTr("(可用: %1/%2)").arg(root.availableChannels).arg(root.totalChannels)
                font.pixelSize: 12
                color: "#86909C"
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 8
            columnSpacing: 8
            rowSpacing: 8

            Repeater {
                model: root.totalChannels

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    radius: 8
                    property bool channelAvailable: index < root.availableChannels
                    property bool channelActive: root.activeChannel === index
                    property bool hasSequences: channelAvailable
                        && typeof ExperimentSequenceStore !== "undefined"
                        && ExperimentSequenceStore.channelHasSequences(index)
                    property bool hasRunning: channelAvailable
                        && typeof ExperimentSequenceStore !== "undefined"
                        && ExperimentSequenceStore.channelHasRunning(index)

                    color: channelActive ? Theme.inesaPrimaryBlue
                          : (channelAvailable ? "#FFFFFF" : "#F5F5F5")
                    border.width: 1
                    border.color: channelActive ? Theme.inesaPrimaryBlue : "#E8E8E8"
                    opacity: channelAvailable ? 1.0 : 0.4

                    Label {
                        anchors.centerIn: parent
                        text: "CH" + (index + 1)
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        color: channelActive ? "#FFFFFF" : (channelAvailable ? "#1D2129" : "#86909C")
                    }

                    Rectangle {
                        visible: hasSequences
                        width: 8
                        height: 8
                        radius: 4
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.topMargin: -2
                        anchors.rightMargin: -2
                        color: hasRunning ? "#52C41A" : "#36CFC9"
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: channelAvailable
                        hoverEnabled: channelAvailable
                        cursorShape: channelAvailable ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: root.channelSelected(index)
                    }
                }
            }
        }
    }
}
