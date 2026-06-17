import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.ExperimentsSeq 1.0

RowLayout {
    id: root

    property var host

    Layout.fillWidth: true
    spacing: 12

    Rectangle {
        Layout.preferredWidth: exportRow.implicitWidth + 32
        Layout.preferredHeight: 36
        radius: 8
        color: exportMouse.containsMouse ? "#F5F5F5" : "#FFFFFF"
        border.width: 1
        border.color: "#E8E8E8"
        Row {
            id: exportRow
            anchors.centerIn: parent
            spacing: 8
            SVG {
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                iconName: "export"
                iconColor: "#1D2129"
                strokeWidth: 2
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("导出")
                font.pixelSize: 14
                color: "#1D2129"
            }
        }
        MouseArea {
            id: exportMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (host)
                    host.openExportDialog()
            }
        }
    }

    Rectangle {
        Layout.preferredWidth: printRow.implicitWidth + 32
        Layout.preferredHeight: 36
        radius: 8
        color: printMouse.containsMouse ? "#F5F5F5" : "#FFFFFF"
        border.width: 1
        border.color: "#E8E8E8"
        Row {
            id: printRow
            anchors.centerIn: parent
            spacing: 8
            SVG {
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                iconName: "print"
                iconColor: "#1D2129"
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("打印")
                font.pixelSize: 14
                color: "#1D2129"
            }
        }
        MouseArea {
            id: printMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (host)
                    host.printSelectedSequence()
            }
        }
    }

    Item { Layout.fillWidth: true }

    Rectangle {
        visible: ExperimentSequenceStore.canUnlock
        Layout.preferredWidth: unlockRow.implicitWidth + 32
        Layout.preferredHeight: 36
        radius: 8
        color: unlockMouse.containsMouse ? "#F5F5F5" : "#FFFFFF"
        border.width: 1
        border.color: "#E8E8E8"
        Row {
            id: unlockRow
            anchors.centerIn: parent
            spacing: 8
            SVG {
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                iconName: "refresh"
                iconColor: "#1D2129"
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("解除锁定")
                font.pixelSize: 14
                color: "#1D2129"
            }
        }
        MouseArea {
            id: unlockMouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: ExperimentSequenceStore.toggleLock()
        }
    }

    Rectangle {
        visible: ExperimentSequenceStore.canLock
        Layout.preferredWidth: lockRow.implicitWidth + 32
        Layout.preferredHeight: 36
        radius: 8
        color: lockMouse.containsMouse ? "#E69900" : "#FF7D00"
        Row {
            id: lockRow
            anchors.centerIn: parent
            spacing: 8
            SVG {
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                iconName: "lock"
                iconColor: "#FFFFFF"
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("锁定序列")
                font.pixelSize: 14
                color: "#FFFFFF"
            }
        }
        MouseArea {
            id: lockMouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: ExperimentSequenceStore.toggleLock()
        }
    }

    Rectangle {
        visible: host && host.sequenceRunning
        Layout.preferredWidth: stopRow.implicitWidth + 32
        Layout.preferredHeight: 36
        radius: 8
        color: stopMouse.containsMouse ? "#D93636" : "#F53F3F"
        Row {
            id: stopRow
            anchors.centerIn: parent
            spacing: 8
            SVG {
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                iconName: "windowMaximize"
                iconColor: "#FFFFFF"
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("停止执行")
                font.pixelSize: 14
                color: "#FFFFFF"
            }
        }
        MouseArea {
            id: stopMouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: {
                if (host) {
                    host.dispatchWorkstationStop()
                    ExperimentSequenceStore.stop()
                }
            }
        }
    }

    Rectangle {
        visible: !host || !host.sequenceRunning
        Layout.preferredWidth: runRow.implicitWidth + 32
        Layout.preferredHeight: 36
        radius: 8
        color: ExperimentSequenceStore.canExecute
               ? (runMouse.containsMouse ? "#1A5A93" : Theme.inesaPrimaryBlue)
               : "#F5F5F5"
        Row {
            id: runRow
            anchors.centerIn: parent
            spacing: 8
            SVG {
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                iconName: "play"
                iconColor: ExperimentSequenceStore.canExecute ? "#FFFFFF" : "#86909C"
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("执行序列")
                font.pixelSize: 14
                color: ExperimentSequenceStore.canExecute ? "#FFFFFF" : "#86909C"
            }
        }
        MouseArea {
            id: runMouse
            anchors.fill: parent
            hoverEnabled: ExperimentSequenceStore.canExecute
            enabled: ExperimentSequenceStore.canExecute
            onClicked: {
                if (!host)
                    return
                if (!host.dispatchWorkstationStart()) {
                    console.warn("[ExperimentsSeq] workstation Start dispatch failed; running sequence locally")
                }
                ExperimentSequenceStore.execute()
            }
        }
    }
}
