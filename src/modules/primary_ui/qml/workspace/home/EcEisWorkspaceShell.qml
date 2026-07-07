import QtQuick
import ec.EIS 1.0

/**
 * 在 PrimaryUI 包内 import ec.EIS，由 EcEisModuleHost 延迟加载。
 * 勿在 EcHomeContent 顶层 import ec.EIS。
 */
Item {
    id: root
    anchors.fill: parent

    EisWorkspacePage {
        anchors.fill: parent
    }
}
