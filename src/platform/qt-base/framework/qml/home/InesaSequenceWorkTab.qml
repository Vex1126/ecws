import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

/**
 * 主页「序列」标签：Ms.SequenceManagement.MainView（与 sequence_management 模块一致）。
 */
Item {
    id: root
    anchors.fill: parent
    clip: true

    Loader {
        id: sequenceLoader
        anchors.fill: parent
        source: "qrc:/qt/qml/Ms/SequenceManagement/qml/MainView.qml"
    }

    Rectangle {
        anchors.fill: parent
        visible: sequenceLoader.status === Loader.Error
        color: Theme.surfaceColor

        Column {
            anchors.centerIn: parent
            spacing: Theme.spacingS
            width: Math.min(parent.width - 48, 520)

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("序列管理模块未安装")
                color: Theme.textPrimary
                font.pixelSize: Theme.fontSizeH3
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("当前构建不包含 Ms.SequenceManagement，已降级为占位页面，不影响主界面启动。")
                color: Theme.textSecondary
                font.pixelSize: Theme.fontSizeBody
            }
        }
    }
}
