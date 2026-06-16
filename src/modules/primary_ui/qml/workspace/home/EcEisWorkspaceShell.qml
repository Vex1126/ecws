import QtQuick
import Ms.EIS 1.0
import Ms.PrimaryUI 1.0

/**
 * 在 PrimaryUI 包内 import Ms.EIS，由 EcEisModuleHost 延迟加载。
 * 勿在 EcHomeContent 顶层 import Ms.EIS。
 */
Item {
    id: root
    anchors.fill: parent

    EisWorkspacePage {
        anchors.fill: parent
    }
}
