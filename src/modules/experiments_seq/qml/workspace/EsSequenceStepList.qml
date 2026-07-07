import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.ExperimentsSeq 1.0
import ec.MethodLibrary 1.0

ColumnLayout {
    id: root

    property var host

    Layout.fillWidth: true
    spacing: 8

    Label {
        visible: !host || !Object.keys(host.selectedSequence).length
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        text: qsTr("从左侧选择一个序列")
        font.pixelSize: 14
        color: "#86909C"
        topPadding: 48
        bottomPadding: 48
    }

    Rectangle {
        visible: host && Object.keys(host.selectedSequence).length && host.selectedSteps.length === 0
        Layout.fillWidth: true
        Layout.preferredHeight: 180
        radius: 8
        color: "transparent"
        border.width: 1
        border.color: "#E8E8E8"
        ColumnLayout {
            anchors.centerIn: parent
            spacing: 12
            SVG {
                Layout.alignment: Qt.AlignHCenter
                width: 48
                height: 48
                iconName: "flaskConical"
                iconColor: "#86909C"
                opacity: 0.3
            }
            Label {
                text: qsTr('暂无步骤，点击"添加步骤"开始构建')
                font.pixelSize: 14
                color: "#86909C"
            }
        }
    }

    Repeater {
        model: host ? host.selectedSteps : []

        EsStepRow {
            Layout.fillWidth: true
            step: modelData
            locked: host ? host.sequenceLocked : false
            stepIndex: index
            stepCount: host ? host.selectedSteps.length : 0
            onMoveUpRequested: ExperimentSequenceStore.moveStep(String(modelData.id), "up")
            onMoveDownRequested: ExperimentSequenceStore.moveStep(String(modelData.id), "down")
            onEditRequested: {
                if (host)
                    host.beginEditStep(modelData)
            }
            onDeleteRequested: ExperimentSequenceStore.deleteStep(String(modelData.id))
        }
    }
}
