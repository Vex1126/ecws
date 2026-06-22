import QtQuick
import QtQuick.Controls
import qtbase
import QmlBenchtop 1.0

/**
 * 主页「定性/分析」等 tab 内嵌：data_process/quantitative_analysis 的 MainView（Ms.QuantitativeAnalysis）。
 * 需与可执行文件同目录存在 Ms/QuantitativeAnalysis 及 quantitative 插件（由工程构建部署）。
 */
Item {
    id: root
    anchors.fill: parent
    clip: true

    Loader {
        id: quantitativeLoader
        anchors.fill: parent
        // Load directly from qrc when the module is packaged; avoid hard import
        // so missing Ms.QuantitativeAnalysis does not block the whole home page.
        source: "qrc:/qt/qml/Ms/QuantitativeAnalysis/qml/MainView.qml"
    }

    Rectangle {
        anchors.fill: parent
        visible: quantitativeLoader.status === Loader.Error
        color: Theme.surfaceColor

        Column {
            anchors.centerIn: parent
            spacing: Theme.spacingS
            width: Math.min(parent.width - 48, 520)

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("定量分析模块未安装")
                color: Theme.textPrimary
                font.pixelSize: Theme.fontSizeH3
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("当前构建不包含 Ms.QuantitativeAnalysis，已降级为占位页面，不影响主界面启动。")
                color: Theme.textSecondary
                font.pixelSize: Theme.fontSizeBody
            }
        }
    }
}
