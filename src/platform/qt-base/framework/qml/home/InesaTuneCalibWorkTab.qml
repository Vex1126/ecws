import QtQuick
import qtbase
import QmlBenchtop 1.0

/**
 * 主页「调谐校准」：从 bin/tune_calib_plugin 加载 Figma 工作台（TuningCalibrationFullPage）
 * TuningCalibrationFullPage.qml（见 msApplicationDirUrl）。
 */
Item {
    id: root
    anchors.fill: parent
    clip: true

    readonly property url _embedUrl: {
        if (typeof msApplicationDirUrl !== "string" || msApplicationDirUrl.length === 0)
            return ""
        return msApplicationDirUrl + "tune_calib_plugin/TuningCalibrationFullPage.qml"
    }

    Loader {
        id: embedLoader
        anchors.fill: parent
        asynchronous: true
        source: _embedUrl
        onLoaded: {
            if (!item)
                return
            if (typeof msEquipmentConnection !== "undefined" && msEquipmentConnection !== null)
                item.equipment = msEquipmentConnection
        }
    }

    Connections {
        target: embedLoader.item
        enabled: embedLoader.item !== null

        function onCloseRequested() {
            var w = ApplicationWindow.window
            if (w && typeof w.closeInesaWorkTabByPage === "function") {
                w.closeInesaWorkTabByPage("tune")
                return
            }
            if (w)
                w.close()
        }
    }
}
