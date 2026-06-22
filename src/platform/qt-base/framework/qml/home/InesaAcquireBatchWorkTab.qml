import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

/**
 * 主页「批处理」标签：仅 Ms.AcquisitionManagement.BatchProcessingPage（内嵌 BatchProcessingView）。
 */
Item {
    id: root
    anchors.fill: parent
    clip: true

    Loader {
        id: acquireBatchLoader
        anchors.fill: parent
        source: "qrc:/qt/qml/Ms/AcquisitionManagement/qml/BatchProcessingPage.qml"
    }

    Rectangle {
        anchors.fill: parent
        visible: acquireBatchLoader.status === Loader.Error
        color: Theme.surfaceColor

        Column {
            anchors.centerIn: parent
            spacing: Theme.spacingS
            width: Math.min(parent.width - 48, 520)

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("批处理模块未安装")
                color: Theme.textPrimary
                font.pixelSize: Theme.fontSizeH3
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("当前构建不包含 Ms.AcquisitionManagement，已降级为占位页面，不影响主界面启动。")
                color: Theme.textSecondary
                font.pixelSize: Theme.fontSizeBody
            }
        }
    }
}
