import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.EIS 1.0

/** DearEIS batch-perform-action for fitting — select data sets, run same settings. */
Popup {
    id: root

    property var popupParent: null
    property var dataSetSummaries: []
    property var fitSettings: ({})

    parent: popupParent || Overlay.overlay
    modal: true
    focus: true
    padding: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    width: Math.min(480, (popupParent ? popupParent.width : 480) - 48)
    height: Math.min(420, (popupParent ? popupParent.height : 420) - 48)
    x: popupParent ? Math.round((popupParent.width - width) / 2) : 0
    y: popupParent ? Math.round((popupParent.height - height) / 2) : 0

    Overlay.modal: Rectangle { color: "#99000000" }

    background: Rectangle {
        color: "#FFFFFF"
        border.color: "#DCE3EB"
        border.width: 1
        radius: 8
    }

    signal batchAccepted(var uuids)

    function openBatch() {
        refreshChecks()
        open()
    }

    function refreshChecks() {
        var states = []
        for (var i = 0; i < dataSetSummaries.length; ++i) {
            var d = dataSetSummaries[i]
            states.push({
                uuid: d.uuid,
                label: d.label || d.name || d.uuid,
                checked: i === 0
            })
        }
        checkModel = states
    }

    property var checkModel: []

    contentItem: ColumnLayout {
        width: root.width
        height: root.height
        spacing: 0

        EisDialogHeader {
            Layout.fillWidth: true
            title: qsTr("批量拟合")
            onCloseClicked: root.close()
        }

        EisDialogSeparator { Layout.fillWidth: true }

        Label {
            Layout.fillWidth: true
            Layout.margins: 12
            wrapMode: Text.WordWrap
            color: Theme.textSecondary
            font.pixelSize: 11
            text: qsTr("勾选要依次拟合的数据集；将使用当前电路与算法设置。")
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            Layout.minimumHeight: 80

            Flickable {
                id: checkFlick
                anchors.fill: parent
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.VerticalFlick
                contentWidth: width
                contentHeight: checkColumn.height

                Column {
                    id: checkColumn
                    width: checkFlick.width
                    spacing: 4
                    Repeater {
                        model: root.checkModel
                        delegate: CheckBox {
                            required property var modelData
                            required property int index
                            width: checkColumn.width
                            text: modelData.label
                            checked: modelData.checked
                            onCheckedChanged: {
                                var copy = root.checkModel.slice()
                                copy[index].checked = checked
                                root.checkModel = copy
                            }
                        }
                    }
                }

                ScrollBar.vertical: ScrollBar {
                    policy: checkFlick.contentHeight > checkFlick.height
                            ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                }
            }
        }

        EisDialogSeparator { Layout.fillWidth: true }

        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 12
            spacing: 8
            Item { Layout.fillWidth: true }
            Button {
                text: qsTr("取消")
                onClicked: root.close()
            }
            Button {
                text: qsTr("开始")
                highlighted: true
                onClicked: {
                    var uuids = []
                    for (var i = 0; i < root.checkModel.length; ++i) {
                        if (root.checkModel[i].checked)
                            uuids.push(root.checkModel[i].uuid)
                    }
                    if (uuids.length === 0)
                        return
                    root.batchAccepted(uuids)
                    root.close()
                }
            }
        }
    }
}
