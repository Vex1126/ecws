import QtQuick
import QtQuick.Controls
import qtbase
import QmlBenchtop 1.0

/**
 * 主页「方法管理(Method)」标签：嵌入 Ms.GeneralMethod.MainView（对齐设计稿 MethodManagementPage）。
 * 依赖 bin 侧 Ms/GeneralMethod 与 ms-core general_method 插件部署。
 */
Item {
    id: root
    anchors.fill: parent
    clip: true

    Loader {
        id: methodMgmtLoader
        anchors.fill: parent
        source: "qrc:/qt/qml/Ms/GeneralMethod/qml/MainView.qml"
    }

    Rectangle {
        anchors.fill: parent
        visible: methodMgmtLoader.status === Loader.Error
        color: Theme.surfaceColor

        Column {
            anchors.centerIn: parent
            spacing: Theme.spacingS
            width: Math.min(parent.width - 48, 520)

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("方法管理模块未安装")
                color: Theme.textPrimary
                font.pixelSize: Theme.fontSizeH3
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("当前构建不包含 Ms.GeneralMethod，已降级为占位页面，不影响主界面启动。")
                color: Theme.textSecondary
                font.pixelSize: Theme.fontSizeBody
            }
        }
    }
}
