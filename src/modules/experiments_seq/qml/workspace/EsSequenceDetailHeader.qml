import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.ExperimentsSeq 1.0

RowLayout {
    id: root

    property var host

    Layout.fillWidth: true
    spacing: 8

    TextField {
        visible: host && host.isEditingName
        Layout.fillWidth: true
        text: host ? host.editingName : ""
        font.pixelSize: 16
        font.weight: Font.Medium
        onTextChanged: {
            if (host)
                host.editingName = text
        }
        onAccepted: {
            if (host)
                host.saveEditName()
        }
        onEditingFinished: {
            if (host)
                host.saveEditName()
        }
        background: Rectangle {
            radius: 8
            border.width: 1
            border.color: Theme.inesaPrimaryBlue
            color: "#FFFFFF"
        }
    }

    Label {
        visible: !host || !host.isEditingName
        text: host && Object.keys(host.selectedSequence).length
              ? String(host.selectedSequence.name || "")
              : qsTr("请选择序列")
        font.pixelSize: 16
        font.weight: Font.Medium
        color: "#1D2129"
        MouseArea {
            anchors.fill: parent
            enabled: host && Object.keys(host.selectedSequence).length && !host.sequenceLocked
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onDoubleClicked: {
                if (host)
                    host.startEditName()
            }
        }
    }

    Rectangle {
        visible: host && host.sequenceLocked
        radius: 6
        color: "#33FF7D00"
        border.width: 1
        border.color: "#4DFF7D00"
        Layout.preferredHeight: 24
        Layout.preferredWidth: lockedTag.implicitWidth + 16
        Label {
            id: lockedTag
            anchors.centerIn: parent
            text: qsTr("已锁定")
            font.pixelSize: 12
            color: "#FF7D00"
        }
    }

    Rectangle {
        visible: host && Object.keys(host.selectedSequence).length && !host.sequenceLocked && !host.sequenceRunning
        Layout.preferredWidth: 32
        Layout.preferredHeight: 32
        radius: 8
        color: paramMouse.containsMouse ? "#F5F5F5" : "transparent"
        SVG {
            anchors.centerIn: parent
            width: 16
            height: 16
            iconName: "settings"
            iconColor: "#86909C"
        }
        MouseArea {
            id: paramMouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: {
                if (host)
                    host.openParametersDialog()
            }
        }
    }

    Item { Layout.fillWidth: true }

    Rectangle {
        visible: host && Object.keys(host.selectedSequence).length && !host.sequenceLocked
        Layout.preferredWidth: addStepRow.implicitWidth + 24
        Layout.preferredHeight: 32
        radius: 8
        color: addStepMouse.containsMouse ? "#1A5A93" : Theme.inesaPrimaryBlue
        Row {
            id: addStepRow
            anchors.centerIn: parent
            spacing: 8
            SVG {
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                iconName: "plus"
                iconColor: "#FFFFFF"
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("添加步骤")
                font.pixelSize: 13
                color: "#FFFFFF"
            }
        }
        MouseArea {
            id: addStepMouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: {
                if (host)
                    host.openAddStepDialog()
            }
        }
    }
}
