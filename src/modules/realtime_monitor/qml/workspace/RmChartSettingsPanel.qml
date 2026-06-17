import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.RealtimeMonitor 1.0

Rectangle {
    id: root
    width: 208
    height: settingsCol.implicitHeight + 32
    radius: 8
    color: "#FFFFFF"
    border.width: 1
    border.color: "#E8E8E8"

    property var settings: ({ zoom: 1, darkBg: false, fontSize: 11, showGrid: true })
    signal settingsPatched(var patch)
    signal closeRequested()

    ColumnLayout {
        id: settingsCol
        width: parent.width - 32
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: 16
        spacing: 16

        RowLayout {
            Layout.fillWidth: true
            Label {
                Layout.fillWidth: true
                text: qsTr("图形样式")
                font.pixelSize: 13
                font.weight: Font.Medium
                color: "#1D2129"
            }
            Rectangle {
                Layout.preferredWidth: 24
                Layout.preferredHeight: 24
                radius: 4
                color: closeMouse.containsMouse ? "#F5F5F5" : "transparent"
                z: 1
                SVG { anchors.centerIn: parent; width: 14; height: 14; iconName: "close"; iconColor: "#86909C" }
                MouseArea {
                    id: closeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.closeRequested()
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            Label { text: qsTr("缩放比例"); font.pixelSize: 12; color: "#86909C" }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Rectangle {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 6
                    border.width: 1
                    border.color: "#E8E8E8"
                    color: zoomOutMouse.containsMouse ? "#F5F5F5" : "#FFFFFF"
                    SVG { anchors.centerIn: parent; width: 14; height: 14; iconName: "search"; iconColor: "#1D2129"; opacity: 0.7 }
                    MouseArea {
                        id: zoomOutMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.settingsPatched({ zoom: Math.max(0.5, Number(root.settings.zoom || 1) - 0.25) })
                    }
                }
                Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: Math.round(Number(root.settings.zoom || 1) * 100) + "%"
                    font.pixelSize: 12
                    color: "#1D2129"
                }
                Rectangle {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 6
                    border.width: 1
                    border.color: "#E8E8E8"
                    color: zoomInMouse.containsMouse ? "#F5F5F5" : "#FFFFFF"
                    SVG { anchors.centerIn: parent; width: 14; height: 14; iconName: "plus"; iconColor: "#1D2129" }
                    MouseArea {
                        id: zoomInMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.settingsPatched({ zoom: Math.min(2.5, Number(root.settings.zoom || 1) + 0.25) })
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            Label { text: qsTr("字体大小"); font.pixelSize: 12; color: "#86909C" }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Rectangle {
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 28
                    radius: 6
                    border.width: 1
                    border.color: "#E8E8E8"
                    color: fontDownMouse.containsMouse ? "#F5F5F5" : "#FFFFFF"
                    Label { anchors.centerIn: parent; text: "A-"; font.pixelSize: 12; color: "#1D2129" }
                    MouseArea {
                        id: fontDownMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.settingsPatched({ fontSize: Math.max(9, Number(root.settings.fontSize || 11) - 1) })
                    }
                }
                Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: Number(root.settings.fontSize || 11) + "px"
                    font.pixelSize: 12
                    color: "#1D2129"
                }
                Rectangle {
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 28
                    radius: 6
                    border.width: 1
                    border.color: "#E8E8E8"
                    color: fontUpMouse.containsMouse ? "#F5F5F5" : "#FFFFFF"
                    Label { anchors.centerIn: parent; text: "A+"; font.pixelSize: 12; color: "#1D2129" }
                    MouseArea {
                        id: fontUpMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.settingsPatched({ fontSize: Math.min(16, Number(root.settings.fontSize || 11) + 1) })
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Label { Layout.fillWidth: true; text: qsTr("深色背景"); font.pixelSize: 12; color: "#1D2129" }
            RmToggleSwitch {
                checked: root.settings.darkBg === true
                onToggled: function(v) { root.settingsPatched({ darkBg: v }) }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Label { Layout.fillWidth: true; text: qsTr("显示网格"); font.pixelSize: 12; color: "#1D2129" }
            RmToggleSwitch {
                checked: root.settings.showGrid !== false
                onToggled: function(v) { root.settingsPatched({ showGrid: v }) }
            }
        }
    }
}
