import QtQuick
import QtQuick.Controls
import ec.ExperimentsSeq 1.0

Column {
    id: root

    property var host
    property var flick

    width: Math.min(flick.width - 48, 1400)
    x: Math.max(24, (flick.width - width) / 2)
    topPadding: 24
    bottomPadding: 24
    spacing: 24

    EsMainViewHeader { host: root.host; width: parent.width }

    Label {
        width: parent.width
        text: host ? host.activeDeviceChannelText : ""
        font.pixelSize: 13
        color: "#86909C"
        wrapMode: Text.WordWrap
    }

    EsChannelGrid {
        width: parent.width
        activeChannel: ExperimentSequenceStore.activeChannel
        availableChannels: ExperimentSequenceStore.availableChannels
        totalChannels: ExperimentSequenceStore.totalChannels
        onChannelSelected: function(ch) { ExperimentSequenceStore.activeChannel = ch }
    }

    Row {
        width: parent.width
        spacing: 24

        EsSequenceListPanel {
            id: seqPanel
            width: Math.max(260, parent.width * 0.25)
            height: Math.max(seqPanel.implicitHeight, stepPanel.implicitHeight)
            activeChannel: ExperimentSequenceStore.activeChannel
            selectedSequenceId: ExperimentSequenceStore.selectedSequenceId
            sequences: ExperimentSequenceStore.currentChannelSequences
            maxSequences: ExperimentSequenceStore.maxSequencesPerChannel
            onCreateRequested: {
                if (host)
                    host.openCreateSequenceDialog()
            }
            onImportRequested: {
                if (host)
                    host.openImportSequenceDialog()
            }
            onSequenceSelected: function(id) { ExperimentSequenceStore.selectSequence(id) }
        }

        EsSequenceDetailPanel {
            id: stepPanel
            host: root.host
            width: parent.width - seqPanel.width - 24
        }
    }
}
