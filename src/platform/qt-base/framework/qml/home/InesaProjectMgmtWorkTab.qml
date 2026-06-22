import QtQuick
import QtQuick.Controls
import qtbase
import QmlBenchtop 1.0

/**
 * 主页「项目管理」标签：直接嵌入 Ms.ProjectManagement.MainView（无 ms-core HomeView 闭环向导）。
 * 依赖 bin 侧 Ms/ProjectManagement 与 ms-core projects 插件部署。
 */
Item {
    id: root
    anchors.fill: parent
    clip: true

    Loader {
        id: projectMgmtLoader
        anchors.fill: parent
        source: "qrc:/qt/qml/Ms/ProjectManagement/qml/MainView.qml"
    }

    Rectangle {
        anchors.fill: parent
        visible: projectMgmtLoader.status === Loader.Error
        color: Theme.surfaceColor

        Column {
            anchors.centerIn: parent
            spacing: Theme.spacingS
            width: Math.min(parent.width - 48, 520)

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("项目管理模块未安装")
                color: Theme.textPrimary
                font.pixelSize: Theme.fontSizeH3
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("当前构建不包含 Ms.ProjectManagement，已降级为占位页面，不影响主界面启动。")
                color: Theme.textSecondary
                font.pixelSize: Theme.fontSizeBody
            }
        }
    }
}
