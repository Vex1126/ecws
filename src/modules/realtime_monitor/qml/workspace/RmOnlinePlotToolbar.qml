import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.RealtimeMonitor 1.0

Rectangle {
    id: root
    implicitHeight: 48
    color: RmDialogTheme.cardBg

    property string plotTitle: ""
    property bool isActive: false
    property bool isPaused: false
    property bool sweep: false
    property string viewMode: "It"
    property bool compensated: true
    property bool lockAxis: false
    property bool showHistory: false
    property bool showSettings: false
    property var chartSettings: ({})

    property alias styleButton: styleBtn

    signal viewModeRequested(string mode)
    signal compensatedToggled()
    signal lockAxisToggled()
    signal showHistoryToggled()
    signal screenshotRequested()

    function closeSettings() {
        showSettings = false
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 8

        SVG { width: 16; height: 16; iconName: "activity"; iconColor: Theme.inesaPrimaryBlue }
        Label {
            text: root.plotTitle
            font.pixelSize: 13
            font.weight: Font.Medium
            color: RmDialogTheme.fgColor
        }

        Rectangle {
            visible: root.isActive && !root.isPaused
            radius: 10
            color: "#1A00B42A"
            border.width: 1
            border.color: "#4D00B42A"
            Layout.preferredHeight: 20
            Layout.preferredWidth: liveTag.implicitWidth + 16
            Label {
                id: liveTag
                anchors.centerIn: parent
                text: "LIVE"
                font.pixelSize: 10
                color: RmDialogTheme.successColor
            }
        }

        Rectangle {
            visible: root.isPaused
            radius: 10
            color: "#1AFF7D00"
            border.width: 1
            border.color: "#4DFF7D00"
            Layout.preferredHeight: 20
            Layout.preferredWidth: pausedTag.implicitWidth + 16
            Label {
                id: pausedTag
                anchors.centerIn: parent
                text: qsTr("已冻结")
                font.pixelSize: 10
                color: RmDialogTheme.warningColor
            }
        }

        Item { Layout.fillWidth: true }

        Row {
            visible: root.sweep
            spacing: 0
            Layout.preferredHeight: 28
            Rectangle {
                width: 52; height: 28; radius: 6
                color: root.viewMode === "IE" ? RmDialogTheme.primaryColor : "#FFFFFF"
                border.width: 1; border.color: RmDialogTheme.borderColor
                Label {
                    anchors.centerIn: parent
                    text: "I–E"
                    font.pixelSize: 11
                    color: root.viewMode === "IE" ? "#FFFFFF" : RmDialogTheme.mutedColor
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.viewModeRequested("IE")
                }
            }
            Rectangle {
                width: 52; height: 28; radius: 6
                color: root.viewMode === "It" ? RmDialogTheme.primaryColor : "#FFFFFF"
                border.width: 1; border.color: RmDialogTheme.borderColor
                Label {
                    anchors.centerIn: parent
                    text: "I–t"
                    font.pixelSize: 11
                    color: root.viewMode === "It" ? "#FFFFFF" : RmDialogTheme.mutedColor
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.viewModeRequested("It")
                }
            }
        }

        RmPlotToolbarButton {
            visible: root.sweep && root.viewMode === "IE"
            label: root.compensated ? qsTr("补偿后 E") : qsTr("补偿前 E")
            iconName: "zap"
            active: root.compensated
            onClicked: root.compensatedToggled()
        }

        RmPlotToolbarButton {
            label: root.lockAxis ? qsTr("已锁定") : qsTr("自适应")
            iconName: root.lockAxis ? "lock" : "refresh"
            active: root.lockAxis
            onClicked: root.lockAxisToggled()
        }

        RmPlotToolbarButton {
            label: qsTr("添加曲线")
            iconName: "plus"
            active: root.showHistory
            onClicked: root.showHistoryToggled()
        }

        RmPlotToolbarButton {
            label: qsTr("截图")
            iconName: "windowMaximize"
            onClicked: root.screenshotRequested()
        }

        Item {
            Layout.preferredHeight: 28
            Layout.preferredWidth: styleBtn.implicitWidth

            RmPlotToolbarButton {
                id: styleBtn
                label: qsTr("样式")
                iconName: "settings"
                active: root.showSettings
                onClicked: root.showSettings = !root.showSettings
            }
        }
    }

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: RmDialogTheme.borderColor
    }
}
