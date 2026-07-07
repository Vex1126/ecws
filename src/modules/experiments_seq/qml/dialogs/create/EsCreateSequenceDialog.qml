import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.ExperimentsSeq 1.0

Popup {
    id: root

    signal confirmed(string name, string copySourceId)

    property string channelLabel: "1"
    property string defaultName: ""
    property string createMode: "blank"
    property string copySourceId: ""

    readonly property var copySequences: ExperimentSequenceStore.sequencesForCopy

    readonly property color fgColor: EsDialogTheme.fgColor
    readonly property color mutedColor: EsDialogTheme.mutedColor
    readonly property color borderColor: EsDialogTheme.borderColor
    readonly property color primaryColor: EsDialogTheme.primaryColor
    readonly property color primaryTint: EsDialogTheme.primaryTint
    readonly property color mutedBg: EsDialogTheme.mutedBg

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 0
    width: parent ? Math.min(512, Math.round(parent.width * 0.9)) : 512
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - implicitHeight) / 2) : 0

    function resetForm() {
        createMode = "blank"
        copySourceId = ""
        nameSection.nameField.text = root.defaultName
    }

    function syncCopySelection() {
        if (!copySourceId)
            return
        for (var i = 0; i < copySequences.length; ++i) {
            if (copySequences[i].id === copySourceId)
                return
        }
        copySourceId = ""
    }

    function confirmCreate() {
        const trimmed = nameSection.nameField.text.trim()
        if (!trimmed)
            return
        if (createMode === "copy" && !copySourceId)
            return
        root.confirmed(trimmed, createMode === "copy" ? copySourceId : "")
        root.close()
    }

    onOpened: {
        resetForm()
        syncCopySelection()
    }

    Connections {
        target: ExperimentSequenceStore
        function onChannelDataChanged() {
            root.syncCopySelection()
        }
    }

    Overlay.modal: Rectangle { color: EsDialogTheme.overlayDimHeavy }

    background: Rectangle {
        radius: EsDialogTheme.dialogRadius
        color: EsDialogTheme.dialogBg
        border.width: 1
        border.color: EsDialogTheme.borderColor
    }

    contentItem: ColumnLayout {
        spacing: 0

        EsDialogHeader {
            title: qsTr("创建新序列")
            onCloseClicked: root.close()
        }

        EsDialogSeparator {}

        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.topMargin: 24
            Layout.bottomMargin: 24
            spacing: 20

            EsCreateSequenceNameField {
                id: nameSection
                host: root
                channelLabel: root.channelLabel
                onAccepted: root.confirmCreate()
            }

            EsCreateSequenceModeCards {
                host: root
                createMode: root.createMode
                onModeSelected: function(mode) {
                    root.createMode = mode
                    if (mode === "blank")
                        root.copySourceId = ""
                }
            }

            EsCreateSequenceCopyList {
                host: root
                visible: root.createMode === "copy"
                copySequences: root.copySequences
                copySourceId: root.copySourceId
                onSourceSelected: function(sourceId) { root.copySourceId = sourceId }
            }
        }

        EsDialogSeparator {}

        EsDialogFooter {
            primaryText: qsTr("创建")
            primaryVisible: true
            onCancelClicked: root.close()
            onPrimaryClicked: root.confirmCreate()
        }
    }
}
