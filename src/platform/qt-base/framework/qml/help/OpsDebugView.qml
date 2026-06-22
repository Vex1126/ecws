import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

/**
 * 运维调试：加载设备联通 MainView（列表总览 / TCP / 连接控制）。
 * 资源路径与 equipment_connection ChildWindow 一致，依赖 bin 下 Ms.EquipmentConnection 模块已部署。
 */
Item {
    id: root
    anchors.fill: parent

    /// 由 InesaHomeWorkspace 在打开「设备调试」标签后调用；若 MainView 尚未就绪则返回 false 以便外层重试
    function applyPendingTelemetryDetail(detail) {
        if (!detail || !detail.pluginId)
            return true
        if (!mainLoader.item || typeof mainLoader.item.openTelemetryDetailDialog !== "function")
            return false
        mainLoader.item.openTelemetryDetailDialog(detail.pluginId, detail.displayName, detail.keywords || [])
        return true
    }

    Loader {
        id: mainLoader
        anchors.fill: parent
        asynchronous: true
        source: "qrc:/qt/qml/Ms/EquipmentConnection/qml/MainView.qml"
    }

    Rectangle {
        anchors.fill: parent
        visible: mainLoader.status === Loader.Error
        color: Theme.surfaceColor
        Label {
            anchors.centerIn: parent
            width: Math.min(parent.width * 0.85, 560)
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: qsTr("未能加载设备联通 MainView。请确认已构建并部署 equipment_connection 模块。")
            font.pixelSize: Theme.fontSizeBody
            color: Theme.errorColor
        }
    }
}
