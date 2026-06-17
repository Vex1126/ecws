import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Ms.ExperimentsSeq 1.0

Rectangle {
    id: root

    property var host

    implicitHeight: stepPanelCol.implicitHeight + 40
    radius: 8
    color: "#FFFFFF"
    border.width: 1
    border.color: "#E8E8E8"

    ColumnLayout {
        id: stepPanelCol
        anchors.fill: parent
        anchors.margins: 20
        spacing: 16

        EsSequenceDetailHeader { host: root.host }

        EsSequenceStepList { host: root.host }

        EsInfoTip {
            Layout.fillWidth: true
            visible: host && Object.keys(host.selectedSequence).length && host.selectedSteps.length > 0
            text: qsTr("删除/移动步骤后Ns编号会自动重排，Loop跳转目标需手动检查调整")
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            visible: host && Object.keys(host.selectedSequence).length
            color: "#E8E8E8"
        }

        EsSequenceActionBar {
            Layout.fillWidth: true
            host: root.host
            visible: host && Object.keys(host.selectedSequence).length
        }
    }
}
