import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.ExperimentsSeq 1.0

Popup {
    id: root
    signal saved(var parameters)

    property string sequenceName: ""
    property var parameters: ({})

    readonly property color fgColor: EsDialogTheme.fgColor
    readonly property color mutedColor: EsDialogTheme.mutedColor
    readonly property color borderColor: EsDialogTheme.borderColor
    readonly property color sectionBg: EsDialogTheme.sectionBg
    readonly property color primaryColor: EsDialogTheme.primaryColor
    readonly property color accentColor: EsDialogTheme.accentColor
    readonly property color accentTint: EsDialogTheme.accentTint
    readonly property color accentBorder: EsDialogTheme.accentBorder

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 0
    width: Math.min(896, (parent ? parent.width : 896) - 40)
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - implicitHeight) / 2) : 0

    readonly property int maxBodyHeight: parent ? Math.round(parent.height * 0.85) - 122 : 640

    function patchParameters(patch) {
        parameters = Object.assign({}, parameters, patch)
    }

    onOpened: {
        parameters = Object.assign({}, ExperimentSequenceStore.defaultParameters(), parameters)
    }

    Overlay.modal: Rectangle { color: EsDialogTheme.overlayDim }
    background: Rectangle {
        radius: EsDialogTheme.dialogRadius
        color: EsDialogTheme.dialogBg
        border.width: 1
        border.color: EsDialogTheme.borderColor
    }

    contentItem: ColumnLayout {
        spacing: 0

        EsDialogHeader {
            title: qsTr("??????")
            subtitle: root.sequenceName
            onCloseClicked: root.close()
        }

        EsDialogSeparator {}

        Flickable {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(formCol.implicitHeight + 48, root.maxBodyHeight)
            clip: true
            contentWidth: width
            contentHeight: formCol.implicitHeight + 48
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}

            ColumnLayout {
                id: formCol
                x: 24
                y: 24
                width: parent.width - 48
                spacing: 24

                EsParametersElectrodeSection { host: root }
                EsParametersAdvancedSection { host: root }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: tipRow.implicitHeight + 24
                    radius: EsDialogTheme.dialogRadius
                    color: root.accentTint
                    border.width: 1
                    border.color: root.accentBorder

                    RowLayout {
                        id: tipRow
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 12
                        spacing: 8

                        SVG {
                            Layout.alignment: Qt.AlignTop
                            Layout.topMargin: 2
                            width: 16
                            height: 16
                            iconName: "info"
                            iconColor: root.accentColor
                            strokeWidth: 1.5
                        }
                        Label {
                            Layout.fillWidth: true
                            text: qsTr("?????????????????????????????")
                            font.pixelSize: 12
                            color: root.accentColor
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }
        }

        EsDialogSeparator {}

        EsDialogFooter {
            primaryText: qsTr("??")
            primaryVisible: true
            onCancelClicked: root.close()
            onPrimaryClicked: {
                root.saved(parameters)
                root.close()
            }
        }
    }
}
