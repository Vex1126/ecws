import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

/// 原主壳第二行（项目根/当前项目/数据路径/门控）；门控展示已迁至 components/StatusBar.qml 底部右侧。
Rectangle {
    id: root
    implicitHeight: 34
    color: "#F7F8FA"

    property var hostSession: null
    property bool instrumentOnlineKnown: false
    property bool instrumentOnline: false

    function shortPath(p, maxLen) {
        if (!p || p.length === 0)
            return qsTr("—")
        var n = maxLen || 42
        if (p.length <= n)
            return p
        var half = Math.floor((n - 1) / 2)
        return p.substring(0, half) + "…" + p.substring(p.length - half)
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.spacingL
        anchors.rightMargin: Theme.spacingL
        spacing: 0

        RowLayout {
            spacing: 4
            Text {
                text: qsTr("项目根")
                font.pixelSize: Theme.fontSizeStatus
                color: Theme.textSecondary
            }
            Text {
                text: root.hostSession ? root.shortPath(root.hostSession.projectsRoot, 36) : qsTr("—")
                font.pixelSize: Theme.fontSizeStatus
                color: Theme.textPrimary
                elide: Text.ElideMiddle
                Layout.maximumWidth: 220
            }
        }

        Rectangle {
            width: 1
            height: 14
            color: "#CCCCCC"
            Layout.leftMargin: 10
            Layout.rightMargin: 10
        }

        RowLayout {
            spacing: 4
            Text {
                text: qsTr("当前项目")
                font.pixelSize: Theme.fontSizeStatus
                color: Theme.textSecondary
            }
            Text {
                text: root.hostSession && root.hostSession.currentProjectName.length > 0
                      ? root.hostSession.currentProjectName
                      : qsTr("—")
                font.pixelSize: Theme.fontSizeStatus
                color: Theme.textPrimary
                elide: Text.ElideRight
                Layout.maximumWidth: 160
            }
        }

        Rectangle {
            width: 1
            height: 14
            color: "#CCCCCC"
            Layout.leftMargin: 10
            Layout.rightMargin: 10
        }

        RowLayout {
            spacing: 4
            Text {
                text: qsTr("数据路径")
                font.pixelSize: Theme.fontSizeStatus
                color: Theme.textSecondary
            }
            Text {
                text: root.hostSession ? root.shortPath(root.hostSession.dataStoragePath, 36) : qsTr("—")
                font.pixelSize: Theme.fontSizeStatus
                color: Theme.textPrimary
                elide: Text.ElideMiddle
                Layout.maximumWidth: 220
            }
        }

        Rectangle {
            width: 1
            height: 14
            color: "#CCCCCC"
            Layout.leftMargin: 10
            Layout.rightMargin: 10
        }

        RowLayout {
            spacing: 4
            Text {
                text: qsTr("仪器")
                font.pixelSize: Theme.fontSizeStatus
                color: Theme.textSecondary
            }
            Text {
                text: !root.instrumentOnlineKnown
                      ? qsTr("—")
                      : (root.instrumentOnline ? qsTr("在线") : qsTr("离线"))
                font.pixelSize: Theme.fontSizeStatus
                color: !root.instrumentOnlineKnown
                       ? Theme.textSecondary
                       : (root.instrumentOnline ? "#27ae60" : Theme.warningColor)
            }
        }

        Rectangle {
            width: 1
            height: 14
            color: "#CCCCCC"
            Layout.leftMargin: 10
            Layout.rightMargin: 10
        }

        RowLayout {
            spacing: 4
            Text {
                text: qsTr("调谐")
                font.pixelSize: Theme.fontSizeStatus
                color: Theme.textSecondary
            }
            Text {
                text: root.hostSession && root.hostSession.tuneQualifiedAuto ? qsTr("通过") : qsTr("未通过")
                font.pixelSize: Theme.fontSizeStatus
                color: root.hostSession && root.hostSession.tuneQualifiedAuto ? "#27ae60" : Theme.warningColor
            }
        }

        Rectangle {
            width: 1
            height: 14
            color: "#CCCCCC"
            Layout.leftMargin: 10
            Layout.rightMargin: 10
        }

        RowLayout {
            spacing: 4
            Text {
                text: qsTr("校准")
                font.pixelSize: Theme.fontSizeStatus
                color: Theme.textSecondary
            }
            Text {
                text: root.hostSession && root.hostSession.calibrationValidAuto ? qsTr("有效") : qsTr("无效")
                font.pixelSize: Theme.fontSizeStatus
                color: root.hostSession && root.hostSession.calibrationValidAuto ? "#27ae60" : Theme.warningColor
            }
        }

        Item {
            Layout.fillWidth: true
        }

        UiActionButton {
            tone: "secondary"
            text: qsTr("刷新门控")
            implicitHeight: 28
            enabled: root.hostSession !== null
            onClicked: {
                if (root.hostSession)
                    root.hostSession.refreshTuneCalibGateFromDataPath()
            }
        }
    }
}
