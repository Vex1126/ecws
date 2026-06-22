import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

Rectangle {
    id: statusBar
    property var deviceDetailDialog: null
    /// 与 Main 注入的 hostSession 一致（原 SessionStatusBar 门控）
    property var hostSession: null
    property bool instrumentOnlineKnown: false
    property bool instrumentOnline: false

    color: "#F0F0F0"
    border.color: Theme.borderColor
    border.width: 1

    property string instrumentStatus: "未联机"
    property string deviceCountText: "0/0"
    property string currentUser: "admin"
    property string softwareVersion: "V0.1"
    property string diskRemaining: "256.8 GB"

    function _instrumentDotColor() {
        if (!statusBar.instrumentOnlineKnown)
            return Theme.textDisabled
        return statusBar.instrumentOnline ? "#27ae60" : Theme.warningColor
    }

    function _instrumentValueText() {
        if (!statusBar.instrumentOnlineKnown)
            return qsTr("—")
        return statusBar.instrumentOnline ? qsTr("在线") : qsTr("离线")
    }

    function _instrumentValueColor() {
        if (!statusBar.instrumentOnlineKnown)
            return Theme.textSecondary
        return statusBar.instrumentOnline ? "#27ae60" : Theme.warningColor
    }

    function _tuneDotColor() {
        if (!statusBar.hostSession)
            return Theme.textDisabled
        return statusBar.hostSession.tuneQualifiedAuto ? "#27ae60" : Theme.warningColor
    }

    function _tuneValueColor() {
        if (!statusBar.hostSession)
            return Theme.textSecondary
        return statusBar.hostSession.tuneQualifiedAuto ? "#27ae60" : Theme.warningColor
    }

    function _calibDotColor() {
        if (!statusBar.hostSession)
            return Theme.textDisabled
        return statusBar.hostSession.calibrationValidAuto ? "#27ae60" : Theme.warningColor
    }

    function _calibValueColor() {
        if (!statusBar.hostSession)
            return Theme.textSecondary
        return statusBar.hostSession.calibrationValidAuto ? "#27ae60" : Theme.warningColor
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.spacingXL
        anchors.rightMargin: Theme.spacingXL
        spacing: 0

        RowLayout {
            spacing: 0

            RowLayout {
                spacing: 4
                Text { text: "仪器状态: "; font.pixelSize: Theme.fontSizeStatus; color: Theme.textSecondary }
                Text {
                    text: statusBar.instrumentStatus
                    font.pixelSize: Theme.fontSizeStatus
                    color: statusBar.instrumentStatus.indexOf("未") >= 0 ? Theme.textSecondary : "#27ae60"
                }
            }

            Rectangle { width: 1; height: 14; color: "#CCCCCC"; Layout.leftMargin: 12; Layout.rightMargin: 12 }

            RowLayout {
                spacing: 4
                Text { text: "设备数量: "; font.pixelSize: Theme.fontSizeStatus; color: Theme.textSecondary }
                Text { text: statusBar.deviceCountText; font.pixelSize: Theme.fontSizeStatus; color: Theme.textPrimary }
            }

            Rectangle { width: 1; height: 14; color: "#CCCCCC"; Layout.leftMargin: 12; Layout.rightMargin: 12 }

            RowLayout {
                spacing: 4
                Text { text: "当前用户: "; font.pixelSize: Theme.fontSizeStatus; color: Theme.textSecondary }
                Text { text: statusBar.currentUser; font.pixelSize: Theme.fontSizeStatus; color: Theme.textPrimary }
            }

            Rectangle { width: 1; height: 14; color: "#CCCCCC"; Layout.leftMargin: 12; Layout.rightMargin: 12 }

            RowLayout {
                spacing: 4
                Text { text: "软件版本: "; font.pixelSize: Theme.fontSizeStatus; color: Theme.textSecondary }
                Text { text: statusBar.softwareVersion; font.pixelSize: Theme.fontSizeStatus; color: Theme.textPrimary }
            }

            Rectangle { width: 1; height: 14; color: "#CCCCCC"; Layout.leftMargin: 12; Layout.rightMargin: 12 }

            RowLayout {
                spacing: 4
                Text { text: "磁盘剩余: "; font.pixelSize: Theme.fontSizeStatus; color: Theme.textSecondary }
                Text { text: statusBar.diskRemaining; font.pixelSize: Theme.fontSizeStatus; color: Theme.textPrimary }
            }
        }

        Item { Layout.fillWidth: true }

        RowLayout {
            spacing: 10
            RowLayout {
                spacing: 4
                Text {
                    text: qsTr("仪器")
                    font.pixelSize: Theme.fontSizeStatus
                    color: Theme.textSecondary
                }
                Rectangle {
                    width: 6
                    height: 6
                    radius: 3
                    color: statusBar._instrumentDotColor()
                    Layout.alignment: Qt.AlignVCenter
                }
                Text {
                    text: statusBar._instrumentValueText()
                    font.pixelSize: Theme.fontSizeStatus
                    color: statusBar._instrumentValueColor()
                }
            }

            Rectangle { width: 1; height: 14; color: "#CCCCCC" }

            RowLayout {
                spacing: 4
                Text {
                    text: qsTr("调谐")
                    font.pixelSize: Theme.fontSizeStatus
                    color: Theme.textSecondary
                }
                Rectangle {
                    width: 6
                    height: 6
                    radius: 3
                    color: statusBar._tuneDotColor()
                    Layout.alignment: Qt.AlignVCenter
                }
                Text {
                    text: statusBar.hostSession && statusBar.hostSession.tuneQualifiedAuto ? qsTr("通过") : qsTr("未通过")
                    font.pixelSize: Theme.fontSizeStatus
                    color: statusBar._tuneValueColor()
                }
            }

            Rectangle { width: 1; height: 14; color: "#CCCCCC" }

            RowLayout {
                spacing: 4
                Text {
                    text: qsTr("校准")
                    font.pixelSize: Theme.fontSizeStatus
                    color: Theme.textSecondary
                }
                Rectangle {
                    width: 6
                    height: 6
                    radius: 3
                    color: statusBar._calibDotColor()
                    Layout.alignment: Qt.AlignVCenter
                }
                Text {
                    text: statusBar.hostSession && statusBar.hostSession.calibrationValidAuto ? qsTr("有效") : qsTr("无效")
                    font.pixelSize: Theme.fontSizeStatus
                    color: statusBar._calibValueColor()
                }
            }

            UiActionButton {
                tone: "secondary"
                text: qsTr("刷新门控")
                implicitHeight: Math.min(28, Math.max(22, Theme.statusBarHeight - 6))
                enabled: statusBar.hostSession !== null
                onClicked: {
                    if (statusBar.hostSession)
                        statusBar.hostSession.refreshTuneCalibGateFromDataPath()
                }
            }
        }
    }
}
